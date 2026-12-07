#!/usr/bin/env python3
"""Package a Release build as an ad-hoc signed app and sign its Sparkle update."""

import argparse
import base64
from email.utils import formatdate
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_TOOLS = ROOT / ".deriveddata-codex/SourcePackages/artifacts/sparkle/Sparkle/bin"
SPARKLE = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"
MACH_LOOKUP = "com.apple.security.temporary-exception.mach-lookup.global-name"


def https_url(value):
    url = urlsplit(value)
    if url.scheme != "https" or not url.hostname or url.username is not None or url.fragment:
        raise argparse.ArgumentTypeError("Expected an HTTPS URL without credentials or a fragment.")
    return value


def normalize_ed25519_public_key(value):
    if not isinstance(value, str):
        raise ValueError("Expected a 32-byte Base64 Ed25519 public key.")
    normalized = value.strip()
    try:
        decoded = base64.b64decode(normalized, validate=True)
    except ValueError as error:
        raise ValueError("Expected a 32-byte Base64 Ed25519 public key.") from error
    if len(decoded) != 32 or base64.b64encode(decoded).decode("ascii") != normalized:
        raise ValueError("Expected a 32-byte Base64 Ed25519 public key.")
    return normalized


def ed25519_public_key(value):
    try:
        return normalize_ed25519_public_key(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError(str(error)) from error


def read_plist(path):
    with path.open("rb") as file:
        return plistlib.load(file)


def write_plist(path, value):
    with path.open("wb") as file:
        plistlib.dump(value, file)


def run(*command):
    subprocess.run(command, stdin=subprocess.DEVNULL, check=True)


def tool_output(*command):
    return subprocess.check_output(command, stdin=subprocess.DEVNULL, text=True).strip()


def binary_uuids(path):
    if not path.is_file():
        raise ValueError(f"Missing Mach-O file: {path}")
    output = tool_output("xcrun", "dwarfdump", "--uuid", path)
    uuids = set(re.findall(r"^UUID: ([0-9A-Fa-f-]{36}) \(([^)]+)\)", output, re.MULTILINE))
    if not {"arm64", "x86_64"}.issubset(arch for _, arch in uuids):
        raise ValueError(f"Expected UUIDs for arm64 and x86_64 in {path}.")
    return uuids


def update_signer(tools, account, key_file, work_dir, stdin_key=None):
    command = (tools / "sign_update",)
    signing_input = None
    if key_file is None:
        options = ("--account", account)
        public_key = tool_output(tools / "generate_keys", *options, "-p")
    else:
        options = ("--ed-key-file", "-")
        if key_file == "-":
            encoded_key = sys.stdin.buffer.read() if stdin_key is None else stdin_key
        else:
            encoded_key = Path(key_file).read_bytes()
        signing_input = encoded_key.strip() + b"\n"
        public_key = public_key_from_seed(base64.b64decode(signing_input.strip(), validate=True))

    def sign(*arguments):
        stdin_option = {"stdin": subprocess.DEVNULL} if signing_input is None else {"input": signing_input}
        result = subprocess.run(
            (*command, *options, *arguments),
            cwd=work_dir,
            capture_output=True,
            check=False,
            **stdin_option,
        )
        if result.returncode != 0:
            raise ValueError(f"Sparkle sign_update failed (exit {result.returncode}).")
        return result.stdout.decode().strip()

    return sign, public_key


def public_key_from_seed(key):
    if len(key) == 96:
        # Legacy Sparkle exports append the public key to the expanded private key.
        public_key = base64.b64encode(key[64:]).decode("ascii")
    elif len(key) == 32:
        # CryptoKit derives the same public key from the seed as Sparkle's signing tool.
        source = """
import CryptoKit
import Foundation

let seed = FileHandle.standardInput.readDataToEndOfFile()
let key = try Curve25519.Signing.PrivateKey(rawRepresentation: seed)
print(key.publicKey.rawRepresentation.base64EncodedString())
"""
        public_key = subprocess.check_output(("xcrun", "swift", "-e", source), input=key).decode().strip()
    else:
        raise ValueError("Expected an Ed25519 private key exported by Sparkle generate_keys.")
    return public_key


def sign_app(app, work_dir, bundle_id):
    frameworks = app / "Contents/Frameworks"
    sparkle = frameworks / "Sparkle.framework"
    version = sparkle / "Versions/Current"
    sign = ("codesign", "--force", "--sign", "-", "--options", "runtime", "--timestamp=none")
    run(*sign, version / "XPCServices/Installer.xpc")
    run(*sign, "--preserve-metadata=entitlements", version / "XPCServices/Downloader.xpc")
    run(*sign, version / "Autoupdate")
    run(*sign, version / "Updater.app")
    for framework in sorted(frameworks.glob("*.framework")):
        run(*sign, framework)

    entitlements = read_plist(ROOT / "Config/AudioMator.entitlements")
    entitlements[MACH_LOOKUP] = [
        name.replace("$(PRODUCT_BUNDLE_IDENTIFIER)", bundle_id) for name in entitlements[MACH_LOOKUP]
    ]
    # Without a Team ID, Library Validation rejects the app's embedded ad-hoc frameworks.
    # Scope this exception to the ad-hoc app, keeping Hardened Runtime and App Sandbox active.
    entitlements["com.apple.security.cs.disable-library-validation"] = True
    entitlements_path = work_dir / "AudioMator.entitlements"
    write_plist(entitlements_path, entitlements)
    run(*sign, "--entitlements", entitlements_path, app)
    run("codesign", "--verify", "--deep", "--strict", "--all-architectures", "--verbose=2", app)


def write_feed(path, archive, signature, info, download_url, release_notes):
    ET.register_namespace("sparkle", SPARKLE[1:-1])
    rss = ET.Element("rss", {"version": "2.0"})
    channel = ET.SubElement(rss, "channel")
    ET.SubElement(channel, "title").text = "AudioMator Updates"
    item = ET.SubElement(channel, "item")
    version = info["CFBundleShortVersionString"]
    ET.SubElement(item, "title").text = f"AudioMator {version}"
    ET.SubElement(item, "pubDate").text = formatdate(usegmt=True)
    ET.SubElement(item, SPARKLE + "version").text = info["CFBundleVersion"]
    ET.SubElement(item, SPARKLE + "shortVersionString").text = version
    ET.SubElement(item, SPARKLE + "minimumSystemVersion").text = info["LSMinimumSystemVersion"]
    if release_notes is not None:
        ET.SubElement(item, "description").text = release_notes.read_text(encoding="utf-8")
    ET.SubElement(item, "enclosure", {
        "url": download_url,
        SPARKLE + "edSignature": signature,
        "length": str(archive.stat().st_size),
        "type": "application/octet-stream",
    })
    ET.indent(rss)
    ET.ElementTree(rss).write(path, encoding="utf-8", xml_declaration=True)


def validate_update_settings(info):
    expiry = info.get("SUSignedFeedFailureExpirationInterval")
    if "SUAllowsAutomaticUpdates" in info or any(info.get(key) is not value for key, value in {
        "SUAutomaticallyUpdate": False,
        "SUEnableAutomaticChecks": False,
        "SUEnableInstallerLauncherService": True,
        "SURequireSignedFeed": True,
        "SUVerifyUpdateBeforeExtraction": True,
    }.items()) or type(expiry) is not int or expiry != 0:
        raise ValueError("The app is missing the required Sparkle update settings.")
    build = info["CFBundleVersion"]
    if not re.fullmatch(r"[0-9]+", build):
        raise ValueError("Expected a numeric AudioMator build number.")


def package(args):
    stdin_key = sys.stdin.buffer.read() if getattr(args, "key_file", None) == "-" else None
    expected_public_key = getattr(args, "expected_public_key", None)
    if expected_public_key is not None:
        expected_public_key = normalize_ed25519_public_key(expected_public_key)
    run("bash", ROOT / "scripts/validate-macos-artifact.sh", args.app)
    info = read_plist(args.app / "Contents/Info.plist")
    validate_update_settings(info)
    build = info["CFBundleVersion"]
    executable = info["CFBundleExecutable"]
    executable_path = Path("Contents/MacOS") / executable
    dsym = args.app.with_name(f"{args.app.name}.dSYM")
    uuids = binary_uuids(args.app / executable_path)
    if binary_uuids(dsym / "Contents/Resources/DWARF" / executable) != uuids:
        raise ValueError(f"The Release executable and {dsym} have different UUIDs.")

    with tempfile.TemporaryDirectory(prefix=".audiomator-update-", dir=args.output.parent) as temporary:
        work_dir = Path(temporary).resolve()
        app = work_dir / "AudioMator.app"
        run("ditto", args.app, app)
        packaged_executable = app / executable_path
        original_size = packaged_executable.stat().st_size
        run("xcrun", "strip", "-S", "-x", packaged_executable)

        tools = args.sparkle_tools.resolve()
        sign_update, public_key = update_signer(
            tools, args.keychain_account, args.key_file, work_dir, stdin_key=stdin_key
        )
        try:
            public_key = normalize_ed25519_public_key(public_key)
        except ValueError as error:
            raise ValueError("Sparkle did not return a valid Ed25519 public key.") from error
        if expected_public_key is not None and public_key != expected_public_key:
            raise ValueError(
                "The signing key's Ed25519 public key does not match --expected-public-key."
            )
        info["SUFeedURL"] = args.appcast_url
        info["SUPublicEDKey"] = public_key
        write_plist(app / "Contents/Info.plist", info)
        bundled_license = app / "Contents/Resources/Sparkle-LICENSE.txt"
        if bundled_license.read_bytes() != (tools.parent / "LICENSE").read_bytes():
            raise ValueError("The bundled Sparkle license differs from the signing tools' distribution.")
        sign_app(app, work_dir, info["CFBundleIdentifier"])
        if binary_uuids(packaged_executable) != uuids:
            raise ValueError("The packaged executable no longer matches the Release dSYM.")
        print(f"Release executable: {original_size:,} → {packaged_executable.stat().st_size:,} bytes", flush=True)

        artifacts = work_dir / "artifacts"
        artifacts.mkdir()
        archive = artifacts / f"AudioMator.{build}.zip"
        run("ditto", "-c", "-k", "--sequesterRsrc", "--keepParent", app, archive)
        signature = sign_update("-p", archive)
        sign_update("--verify", archive, signature)

        appcast = artifacts / "appcast.xml"
        write_feed(appcast, archive, signature, info, args.download_url, args.release_notes)
        sign_update(appcast)
        sign_update("--verify", appcast)
        artifacts.rename(args.output)
    print(f"Packaged {args.output / archive.name} and {args.output / appcast.name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", type=Path, help="Unsigned Release AudioMator.app with its matching sibling dSYM")
    parser.add_argument("output", type=Path, help="New directory for the ZIP and signed appcast")
    parser.add_argument("--appcast-url", required=True, type=https_url, help="Stable HTTPS feed URL")
    parser.add_argument("--download-url", required=True, type=https_url, help="HTTPS URL of the final ZIP")
    key = parser.add_mutually_exclusive_group(required=True)
    key.add_argument("--keychain-account", help="Sparkle account created with generate_keys")
    key.add_argument("--key-file", help="Sparkle private-key export path, or '-' to read it from stdin")
    parser.add_argument(
        "--expected-public-key",
        type=ed25519_public_key,
        help="Expected 32-byte Base64 Ed25519 SUPublicEDKey that the signing key must match",
    )
    parser.add_argument("--release-notes", type=Path, help="Optional HTML release notes to embed in the appcast")
    parser.add_argument("--sparkle-tools", type=Path, default=DEFAULT_TOOLS, help="Sparkle distribution bin directory")
    args = parser.parse_args()

    if args.output.exists() or args.output.is_symlink():
        parser.error("Output directory already exists.")
    if not args.output.parent.is_dir():
        parser.error("The output directory's parent must exist.")
    try:
        package(args)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"Packaging failed: {error}\n")


if __name__ == "__main__":
    main()
