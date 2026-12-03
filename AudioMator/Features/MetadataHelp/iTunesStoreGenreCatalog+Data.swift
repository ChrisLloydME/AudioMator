import Foundation

nonisolated extension iTunesStoreGenreCatalog {
    private static let builtInSnapshotDate = "2026-12-03"

    static func makeBuiltIn() -> iTunesStoreGenreCatalog {
        var rows: [Row] = []
        rows.reserveCapacity(2922)
        rows.append(contentsOf: parseTable(appStoreTable, mediaID: 36))
        rows.append(contentsOf: parseTable(audiobooksTable, mediaID: 50000024))
        rows.append(contentsOf: parseTable(booksTable, mediaID: 38))
        rows.append(contentsOf: parseTable(fitnessMusicTable, mediaID: 500))
        rows.append(contentsOf: parseTable(iPodGamesTable, mediaID: 35))
        rows.append(contentsOf: parseTable(iTunesUTable, mediaID: 40000000))
        rows.append(contentsOf: parseTable(macAppStoreTable, mediaID: 39))
        rows.append(contentsOf: parseTable(moviesTable, mediaID: 33))
        rows.append(contentsOf: parseTable(musicTable, mediaID: 34))
        rows.append(contentsOf: parseTable(musicVideosTable, mediaID: 31))
        rows.append(contentsOf: parseTable(podcastsTable, mediaID: 26))
        rows.append(contentsOf: parseTable(textbooksTable, mediaID: 40))
        rows.append(contentsOf: parseTable(tonesTable, mediaID: 37))
        rows.append(contentsOf: parseTable(tvShowsTable, mediaID: 32))
        return iTunesStoreGenreCatalog(snapshotDate: builtInSnapshotDate, rows: rows)
    }

    // App Store (mediaID: 36, 89 entries)
    private static let appStoreTable = #"""
    36	App Store
    6000	Business	App Store
    6001	Weather	App Store
    6002	Utilities	App Store
    6003	Travel	App Store
    6004	Sports	App Store
    6005	Social Networking	App Store
    6006	Reference	App Store
    6007	Productivity	App Store
    6008	Photo & Video	App Store
    6009	News	App Store
    6010	Navigation	App Store
    6011	Music	App Store
    6012	Lifestyle	App Store
    6013	Health & Fitness	App Store
    6014	Games	App Store
    7001	Action	App Store › Games
    7002	Adventure	App Store › Games
    7003	Casual	App Store › Games
    7004	Board	App Store › Games
    7005	Card	App Store › Games
    7006	Casino	App Store › Games
    7007	Dice	App Store › Games
    7008	Educational	App Store › Games
    7009	Family	App Store › Games
    7011	Music	App Store › Games
    7012	Puzzle	App Store › Games
    7013	Racing	App Store › Games
    7014	Roleplaying	App Store › Games
    7015	Simulation	App Store › Games
    7016	Sports	App Store › Games
    7017	Strategy	App Store › Games
    7018	Trivia	App Store › Games
    7019	Word	App Store › Games
    6015	Finance	App Store
    6016	Entertainment	App Store
    6017	Education	App Store
    6018	Books	App Store
    6020	Medical	App Store
    6021	Magazines & Newspapers	App Store
    13001	News & Politics	App Store › Magazines & Newspapers
    13002	Fashion & Style	App Store › Magazines & Newspapers
    13003	Home & Garden	App Store › Magazines & Newspapers
    13004	Outdoors & Nature	App Store › Magazines & Newspapers
    13005	Sports & Leisure	App Store › Magazines & Newspapers
    13006	Automotive	App Store › Magazines & Newspapers
    13007	Arts & Photography	App Store › Magazines & Newspapers
    13008	Brides & Weddings	App Store › Magazines & Newspapers
    13009	Business & Investing	App Store › Magazines & Newspapers
    13010	Children's Magazines	App Store › Magazines & Newspapers
    13011	Computers & Internet	App Store › Magazines & Newspapers
    13012	Cooking, Food & Drink	App Store › Magazines & Newspapers
    13013	Crafts & Hobbies	App Store › Magazines & Newspapers
    13014	Electronics & Audio	App Store › Magazines & Newspapers
    13015	Entertainment	App Store › Magazines & Newspapers
    13017	Health, Mind & Body	App Store › Magazines & Newspapers
    13018	History	App Store › Magazines & Newspapers
    13019	Literary Magazines & Journals	App Store › Magazines & Newspapers
    13020	Men's Interest	App Store › Magazines & Newspapers
    13021	Movies & Music	App Store › Magazines & Newspapers
    13023	Parenting & Family	App Store › Magazines & Newspapers
    13024	Pets	App Store › Magazines & Newspapers
    13025	Professional & Trade	App Store › Magazines & Newspapers
    13026	Regional News	App Store › Magazines & Newspapers
    13027	Science	App Store › Magazines & Newspapers
    13028	Teens	App Store › Magazines & Newspapers
    13029	Travel & Regional	App Store › Magazines & Newspapers
    13030	Women's Interest	App Store › Magazines & Newspapers
    6022	Catalogs	App Store
    6023	Food & Drink	App Store
    6024	Shopping	App Store
    6025	Stickers	App Store
    16001	Emoji & Expressions	App Store › Stickers
    16003	Animals & Nature	App Store › Stickers
    16005	Art	App Store › Stickers
    16006	Celebrations	App Store › Stickers
    16007	Celebrities	App Store › Stickers
    16008	Comics & Cartoons	App Store › Stickers
    16009	Eating & Drinking	App Store › Stickers
    16010	Gaming	App Store › Stickers
    16014	Movies & TV	App Store › Stickers
    16015	Music	App Store › Stickers
    16017	People	App Store › Stickers
    16019	Places & Objects	App Store › Stickers
    16021	Sports & Activities	App Store › Stickers
    16025	Kids & Family	App Store › Stickers
    16026	Fashion	App Store › Stickers
    6026	Developer Tools	App Store
    6027	Graphics & Design	App Store
    """#

    // Audiobooks (mediaID: 50000024, 27 entries)
    private static let audiobooksTable = #"""
    50000024	Audiobooks
    74	News	Audiobooks
    75	Programs & Performances	Audiobooks
    50000040	Fiction	Audiobooks
    50000041	Arts & Entertainment	Audiobooks
    50000042	Biographies & Memoirs	Audiobooks
    50000043	Business & Personal Finance	Audiobooks
    50000044	Kids & Young Adults	Audiobooks
    50000045	Classics	Audiobooks
    50000046	Comedy	Audiobooks
    50000047	Drama & Poetry	Audiobooks
    50000048	Speakers & Storytellers	Audiobooks
    50000049	History	Audiobooks
    50000050	Languages	Audiobooks
    50000051	Mysteries & Thrillers	Audiobooks
    50000052	Nonfiction	Audiobooks
    50000053	Religion & Spirituality	Audiobooks
    50000054	Science & Nature	Audiobooks
    50000055	Sci-Fi & Fantasy	Audiobooks
    50000056	Self-Development	Audiobooks
    50000057	Sports & Outdoors	Audiobooks
    50000058	Technology	Audiobooks
    50000059	Travel & Adventure	Audiobooks
    50000069	Romance	Audiobooks
    50000070	Audiobooks Latino	Audiobooks
    50000092	Erotica	Audiobooks
    50000093	Light Novels	Audiobooks
    """#

    // Books (mediaID: 38, 533 entries)
    private static let booksTable = #"""
    38	Books
    9002	Nonfiction	Books
    10038	Family & Relationships	Books › Nonfiction
    11273	Family & Childcare	Books › Nonfiction › Family & Relationships
    11274	Love & Romance	Books › Nonfiction › Family & Relationships
    10091	Philosophy	Books › Nonfiction
    11077	Aesthetics	Books › Nonfiction › Philosophy
    11078	Epistemology	Books › Nonfiction › Philosophy
    11079	Ethics	Books › Nonfiction › Philosophy
    11080	Language	Books › Nonfiction › Philosophy
    11081	Logic	Books › Nonfiction › Philosophy
    11082	Metaphysics	Books › Nonfiction › Philosophy
    11083	Political Philosophy	Books › Nonfiction › Philosophy
    11084	Religion	Books › Nonfiction › Philosophy
    11317	Political Philosophy	Books › Nonfiction › Philosophy
    11319	Philosophy of Language	Books › Nonfiction › Philosophy
    11320	Philosophy of Religion	Books › Nonfiction › Philosophy
    10120	Social Science	Books › Nonfiction
    11070	Anthropology	Books › Nonfiction › Social Science
    11071	Archaeology	Books › Nonfiction › Social Science
    11072	Civics	Books › Nonfiction › Social Science
    11073	Government	Books › Nonfiction › Social Science
    11074	Social Studies	Books › Nonfiction › Social Science
    11075	Social Welfare	Books › Nonfiction › Social Science
    11076	Society	Books › Nonfiction › Social Science
    11327	Sociology	Books › Nonfiction › Social Science
    10138	Transportation	Books › Nonfiction
    10149	True Crime	Books › Nonfiction
    9003	Romance	Books
    10056	Erotic Romance	Books › Romance
    10057	Contemporary Romance	Books › Romance
    10058	Paranormal Romance	Books › Romance
    10059	Historical Romance	Books › Romance
    10060	Romance Short Stories	Books › Romance
    10061	Romantic Suspense	Books › Romance
    10062	Western Romance	Books › Romance
    11040	New Adult Romance	Books › Romance
    11042	Romantic Comedies	Books › Romance
    11043	LGBTQIA+ Romance	Books › Romance
    11229	Inspirational Romance	Books › Romance
    11231	Holiday Romance	Books › Romance
    11232	Wholesome Romance	Books › Romance
    11233	Military Romance	Books › Romance
    50000091	Multicultural Romance	Books › Romance
    9004	Travel & Adventure	Books
    10139	Travel in Africa	Books › Travel & Adventure
    10140	Travel in Asia	Books › Travel & Adventure
    10141	Specialty Travel	Books › Travel & Adventure
    10142	Travel in Canada	Books › Travel & Adventure
    10143	Travel in the Caribbean	Books › Travel & Adventure
    10144	Travel in Latin America	Books › Travel & Adventure
    10145	Travel Essays & Memoirs	Books › Travel & Adventure
    10146	Travel in Europe	Books › Travel & Adventure
    10147	Travel in the Middle East	Books › Travel & Adventure
    10148	Travel in the United States	Books › Travel & Adventure
    9007	Arts & Entertainment	Books
    10002	Art & Architecture	Books › Arts & Entertainment
    11018	Urban Planning	Books › Arts & Entertainment › Art & Architecture
    10036	Theater	Books › Arts & Entertainment
    10067	Games	Books › Arts & Entertainment
    10087	Music	Books › Arts & Entertainment
    10089	Performing Arts	Books › Arts & Entertainment
    10092	Photography	Books › Arts & Entertainment
    11019	Dance	Books › Arts & Entertainment
    11020	Fashion	Books › Arts & Entertainment
    11021	Film	Books › Arts & Entertainment
    11022	Interior Design	Books › Arts & Entertainment
    11023	Media Arts	Books › Arts & Entertainment
    11024	Radio	Books › Arts & Entertainment
    11025	TV	Books › Arts & Entertainment
    11026	Visual Arts	Books › Arts & Entertainment
    11234	Art History	Books › Arts & Entertainment
    11236	Design	Books › Arts & Entertainment
    9008	Biographies & Memoirs	Books
    11027	Arts & Entertainment	Books › Biographies & Memoirs
    11028	Business Bios & Memoirs	Books › Biographies & Memoirs
    11029	Culinary Bios & Memoirs	Books › Biographies & Memoirs
    11030	LGBTQIA+ Bios & Memoirs	Books › Biographies & Memoirs
    11031	Historical Bios & Memoirs	Books › Biographies & Memoirs
    11032	Literary Bios & Memoirs	Books › Biographies & Memoirs
    11033	Media Bios & Memoirs	Books › Biographies & Memoirs
    11034	Military Bios & Memoirs	Books › Biographies & Memoirs
    11035	Political Bios & Memoirs	Books › Biographies & Memoirs
    11036	Religious Bios & Memoirs	Books › Biographies & Memoirs
    11037	Science and Tech Bios & Memoirs	Books › Biographies & Memoirs
    11038	Sports Bios & Memoirs	Books › Biographies & Memoirs
    11039	Women’s Bios & Memoirs	Books › Biographies & Memoirs
    9009	Business & Personal Finance	Books
    10005	Industries & Professions	Books › Business & Personal Finance
    10006	Marketing & Sales	Books › Business & Personal Finance
    10007	Small Business & Entrepreneurship	Books › Business & Personal Finance
    10008	Personal Finance	Books › Business & Personal Finance
    10009	Business Reference	Books › Business & Personal Finance
    10010	Careers	Books › Business & Personal Finance
    10011	Economics	Books › Business & Personal Finance
    10012	Investing	Books › Business & Personal Finance
    10013	Finance	Books › Business & Personal Finance
    10014	Management & Leadership	Books › Business & Personal Finance
    11243	Accounting	Books › Business & Personal Finance
    11244	Hospitality	Books › Business & Personal Finance
    11245	Real Estate	Books › Business & Personal Finance
    9010	Children & Teens	Books
    10081	Children's Fiction	Books › Children & Teens
    10082	Children's Nonfiction	Books › Children & Teens
    9012	Humor	Books
    11246	Jokes & Riddles	Books › Humor
    9015	History	Books
    10070	African History	Books › History
    10071	History of the Americas	Books › History
    10072	Ancient History	Books › History
    10073	Asian History	Books › History
    10074	Australian & Oceanic History	Books › History
    10075	European History	Books › History
    10076	Latin American History	Books › History
    10077	Middle Eastern History	Books › History
    10078	Military History	Books › History
    10079	U.S. History	Books › History
    10080	World History	Books › History
    9018	Religion & Spirituality	Books
    10003	Bibles	Books › Religion & Spirituality
    10105	Bible Studies	Books › Religion & Spirituality
    10106	Buddhism	Books › Religion & Spirituality
    10107	Christianity	Books › Religion & Spirituality
    10108	Hinduism	Books › Religion & Spirituality
    10109	Islam	Books › Religion & Spirituality
    10110	Judaism	Books › Religion & Spirituality
    11247	Comparative Religion	Books › Religion & Spirituality
    9019	Science & Nature	Books
    10085	Mathematics	Books › Science & Nature
    11295	Advanced Mathematics	Books › Science & Nature › Mathematics
    11296	Algebra	Books › Science & Nature › Mathematics
    11297	Arithmetic	Books › Science & Nature › Mathematics
    11298	Calculus	Books › Science & Nature › Mathematics
    11299	Geometry	Books › Science & Nature › Mathematics
    11300	Statistics	Books › Science & Nature › Mathematics
    10088	Nature	Books › Science & Nature
    10111	Astronomy	Books › Science & Nature
    10112	Chemistry	Books › Science & Nature
    10113	Earth Sciences	Books › Science & Nature
    10114	Science & Nature Essays	Books › Science & Nature
    10115	Science History	Books › Science & Nature
    10116	Life Sciences	Books › Science & Nature
    10117	Physics	Books › Science & Nature
    10118	Science Reference	Books › Science & Nature
    11063	Agriculture	Books › Science & Nature
    11064	Atmosphere	Books › Science & Nature
    11065	Biology	Books › Science & Nature
    11066	Ecology	Books › Science & Nature
    11067	Environment	Books › Science & Nature
    11068	Geography	Books › Science & Nature
    11069	Geology	Books › Science & Nature
    9020	Sci-Fi & Fantasy	Books
    10044	Fantasy	Books › Sci-Fi & Fantasy
    11001	Contemporary	Books › Sci-Fi & Fantasy › Fantasy
    11002	Epic Fantasy	Books › Sci-Fi & Fantasy › Fantasy
    11003	Historical Fantasy	Books › Sci-Fi & Fantasy › Fantasy
    11004	Paranormal Fantasy	Books › Sci-Fi & Fantasy › Fantasy
    11005	Fantasy Short Stories	Books › Sci-Fi & Fantasy › Fantasy
    11275	Urban Fantasy	Books › Sci-Fi & Fantasy › Fantasy
    10063	Science Fiction	Books › Sci-Fi & Fantasy
    10064	Science Fiction	Books › Sci-Fi & Fantasy
    11006	Adventure Sci-Fi	Books › Sci-Fi & Fantasy › Science Fiction
    11007	High Tech Sci-Fi	Books › Sci-Fi & Fantasy › Science Fiction
    11008	Sci-Fi Short Stories	Books › Sci-Fi & Fantasy › Science Fiction
    9024	Lifestyle & Home	Books
    10001	Antiques & Collectibles	Books › Lifestyle & Home
    10034	Crafts & Hobbies	Books › Lifestyle & Home
    10068	Gardening	Books › Lifestyle & Home
    10090	Pets	Books › Lifestyle & Home
    9025	Health, Mind & Body	Books
    10004	Spirituality	Books › Health, Mind & Body
    10069	Health & Fitness	Books › Health, Mind & Body
    10094	Psychology	Books › Health, Mind & Body
    10119	Self-Improvement	Books › Health, Mind & Body
    11062	Diet & Nutrition	Books › Health, Mind & Body
    9026	Comics & Graphic Novels	Books
    10015	Graphic Novels	Books › Comics & Graphic Novels
    10016	Manga	Books › Comics & Graphic Novels
    11051	School Life Manga	Books › Comics & Graphic Novels › Manga
    11052	Human Drama Manga	Books › Comics & Graphic Novels › Manga
    11053	Family Life Manga	Books › Comics & Graphic Novels › Manga
    11337	Shōnen Manga	Books › Comics & Graphic Novels › Manga
    11338	Seinen Manga	Books › Comics & Graphic Novels › Manga
    11339	Shōjo Manga	Books › Comics & Graphic Novels › Manga
    11340	Josei Manga	Books › Comics & Graphic Novels › Manga
    11341	Manga	Books › Comics & Graphic Novels › Manga
    11342	BL Manga	Books › Comics & Graphic Novels › Manga
    11343	Comic Essay Manga	Books › Comics & Graphic Novels › Manga
    11344	Dystopian Manga	Books › Comics & Graphic Novels › Manga
    11345	Isekai Manga	Books › Comics & Graphic Novels › Manga
    11346	Magical Girl Manga	Books › Comics & Graphic Novels › Manga
    11347	Media Tie-In Manga	Books › Comics & Graphic Novels › Manga
    11348	Supernatural Manga	Books › Comics & Graphic Novels › Manga
    11349	Yuri	Books › Comics & Graphic Novels › Manga
    50000071	Action	Books › Comics & Graphic Novels › Manga
    50000072	Comedy Manga	Books › Comics & Graphic Novels › Manga
    50000073	Erotic Manga	Books › Comics & Graphic Novels › Manga
    50000074	Fantasy Manga	Books › Comics & Graphic Novels › Manga
    50000075	Yonkoma Manga	Books › Comics & Graphic Novels › Manga
    50000076	LGBTQIA+ Manga	Books › Comics & Graphic Novels › Manga
    50000077	Hard-Boiled Manga	Books › Comics & Graphic Novels › Manga
    50000078	Superhero Manga	Books › Comics & Graphic Novels › Manga
    50000079	Historical Fiction Manga	Books › Comics & Graphic Novels › Manga
    50000080	Mecha Manga	Books › Comics & Graphic Novels › Manga
    50000081	Mystery Manga	Books › Comics & Graphic Novels › Manga
    50000082	Nonfiction Manga	Books › Comics & Graphic Novels › Manga
    50000083	Religious Manga	Books › Comics & Graphic Novels › Manga
    50000084	Romance Manga	Books › Comics & Graphic Novels › Manga
    50000085	Romantic Comedy Manga	Books › Comics & Graphic Novels › Manga
    50000086	Science Fiction Manga	Books › Comics & Graphic Novels › Manga
    50000087	Sports Manga	Books › Comics & Graphic Novels › Manga
    50000089	Horror Manga	Books › Comics & Graphic Novels › Manga
    50000090	Comics	Books › Comics & Graphic Novels
    50000094	Webtoons	Books › Comics & Graphic Novels
    50000095	Fantasy	Books › Comics & Graphic Novels › Webtoons
    50000096	Horror	Books › Comics & Graphic Novels › Webtoons
    50000097	Comedy	Books › Comics & Graphic Novels › Webtoons
    50000098	Action	Books › Comics & Graphic Novels › Webtoons
    50000099	Human Drama	Books › Comics & Graphic Novels › Webtoons
    50000100	Mystery	Books › Comics & Graphic Novels › Webtoons
    50000101	Romance	Books › Comics & Graphic Novels › Webtoons
    50000102	School Drama	Books › Comics & Graphic Novels › Webtoons
    50000103	Romantic Comedy	Books › Comics & Graphic Novels › Webtoons
    50000104	Family Drama	Books › Comics & Graphic Novels › Webtoons
    50000105	Science Fiction	Books › Comics & Graphic Novels › Webtoons
    50000106	Sports	Books › Comics & Graphic Novels › Webtoons
    50000107	Isekai	Books › Comics & Graphic Novels › Webtoons
    50000108	Historical Fiction	Books › Comics & Graphic Novels › Webtoons
    50000109	Hard-Boiled	Books › Comics & Graphic Novels › Webtoons
    50000110	Martial Arts	Books › Comics & Graphic Novels › Webtoons
    50000111	Crime & Thriller	Books › Comics & Graphic Novels › Webtoons
    50000112	War	Books › Comics & Graphic Novels › Webtoons
    50000113	Occult & Exorcism	Books › Comics & Graphic Novels › Webtoons
    50000114	Game	Books › Comics & Graphic Novels › Webtoons
    50000115	Hero	Books › Comics & Graphic Novels › Webtoons
    50000116	Daily	Books › Comics & Graphic Novels › Webtoons
    50000117	Arts	Books › Comics & Graphic Novels › Webtoons
    50000118	Monster	Books › Comics & Graphic Novels › Webtoons
    50000119	Modern	Books › Comics & Graphic Novels › Webtoons
    50000120	Yaoi	Books › Comics & Graphic Novels › Webtoons
    9027	Computers & Internet	Books
    10017	Computers	Books › Computers & Internet
    10018	Databases	Books › Computers & Internet
    10019	Digital Media	Books › Computers & Internet
    10020	Internet	Books › Computers & Internet
    10021	Network	Books › Computers & Internet
    10022	Operating Systems	Books › Computers & Internet
    10023	Programming	Books › Computers & Internet
    10024	Software	Books › Computers & Internet
    10025	System Administration	Books › Computers & Internet
    9028	Cookbooks, Food & Wine	Books
    10026	Beverages	Books › Cookbooks, Food & Wine
    10027	Cookbooks	Books › Cookbooks, Food & Wine
    10028	Special Diet Cookbooks	Books › Cookbooks, Food & Wine
    10029	Special Occasion Cookbooks	Books › Cookbooks, Food & Wine
    10030	Cooking Methods	Books › Cookbooks, Food & Wine
    10031	Food & Wine Reference	Books › Cookbooks, Food & Wine
    10032	Regional & Ethnic Cookbooks	Books › Cookbooks, Food & Wine
    10033	Specific Ingredient Cookbooks	Books › Cookbooks, Food & Wine
    11255	Culinary Arts	Books › Cookbooks, Food & Wine
    9029	Professional & Technical	Books
    10035	Design	Books › Professional & Technical
    10037	Education	Books › Professional & Technical
    11009	Language Arts & Disciplines	Books › Professional & Technical › Education
    10083	Law	Books › Professional & Technical
    10086	Medical	Books › Professional & Technical
    11301	Veterinary	Books › Professional & Technical › Medical
    11302	Neuroscience	Books › Professional & Technical › Medical
    11303	Immunology	Books › Professional & Technical › Medical
    11304	Nursing	Books › Professional & Technical › Medical
    11305	Pharmacology & Toxicology	Books › Professional & Technical › Medical
    11306	Anatomy & Physiology	Books › Professional & Technical › Medical
    11307	Dentistry	Books › Professional & Technical › Medical
    11308	Emergency Medicine	Books › Professional & Technical › Medical
    11309	Genetics	Books › Professional & Technical › Medical
    11310	Psychiatry	Books › Professional & Technical › Medical
    11311	Radiology	Books › Professional & Technical › Medical
    11312	Alternative Medicine	Books › Professional & Technical › Medical
    10137	Engineering	Books › Professional & Technical
    11329	Aeronautics	Books › Professional & Technical › Engineering
    11330	Chemical & Petroleum Engineering	Books › Professional & Technical › Engineering
    11331	Civil Engineering	Books › Professional & Technical › Engineering
    11332	Computer Science	Books › Professional & Technical › Engineering
    11333	Electrical Engineering	Books › Professional & Technical › Engineering
    11334	Environmental Engineering	Books › Professional & Technical › Engineering
    11335	Mechanical Engineering	Books › Professional & Technical › Engineering
    11336	Power Resources	Books › Professional & Technical › Engineering
    9030	Parenting	Books
    9031	Fiction & Literature	Books
    10039	Action & Adventure	Books › Fiction & Literature
    10040	Black Literature	Books › Fiction & Literature
    10041	Religious Fiction	Books › Fiction & Literature
    10042	Classics	Books › Fiction & Literature
    10043	Erotica	Books › Fiction & Literature
    10045	LGBTQIA+ Fiction	Books › Fiction & Literature
    10046	Ghost Stories	Books › Fiction & Literature
    10047	Historical Fiction	Books › Fiction & Literature
    10048	Horror	Books › Fiction & Literature
    10049	Literary Fiction	Books › Fiction & Literature
    10065	Short Stories	Books › Fiction & Literature
    10084	Literary Criticism	Books › Fiction & Literature
    10093	Poetry	Books › Fiction & Literature
    11044	Essays	Books › Fiction & Literature
    11045	Literary Anthologies	Books › Fiction & Literature
    11046	Comparative Literature	Books › Fiction & Literature
    11047	Drama	Books › Fiction & Literature
    11049	Fairy Tales, Myths & Fables	Books › Fiction & Literature
    11050	Family Fiction & Literature	Books › Fiction & Literature
    50000088	Light Novels	Books › Fiction & Literature
    9032	Mysteries & Thrillers	Books
    10050	Hard-Boiled Mysteries	Books › Mysteries & Thrillers
    10051	Historical Mysteries	Books › Mysteries & Thrillers
    10052	Police Procedural	Books › Mysteries & Thrillers
    10053	Mystery Short Stories	Books › Mysteries & Thrillers
    10054	Detective Novels	Books › Mysteries & Thrillers
    10055	Women Sleuths	Books › Mysteries & Thrillers
    11259	Cozy Mysteries	Books › Mysteries & Thrillers
    9033	Reference	Books
    10066	Foreign Languages	Books › Reference
    11276	Arabic Language Studies	Books › Reference › Foreign Languages
    11277	Bilingual Editions	Books › Reference › Foreign Languages
    11278	African Language Studies	Books › Reference › Foreign Languages
    11279	Ancient Languages	Books › Reference › Foreign Languages
    11280	Chinese Language Studies	Books › Reference › Foreign Languages
    11281	English Language Studies	Books › Reference › Foreign Languages
    11282	French Language Studies	Books › Reference › Foreign Languages
    11283	German Language Studies	Books › Reference › Foreign Languages
    11284	Hebrew Language Studies	Books › Reference › Foreign Languages
    11285	Hindi Language Studies	Books › Reference › Foreign Languages
    11286	Italian Language Studies	Books › Reference › Foreign Languages
    11287	Japanese Language Studies	Books › Reference › Foreign Languages
    11288	Korean Language Studies	Books › Reference › Foreign Languages
    11289	Linguistics	Books › Reference › Foreign Languages
    11290	Language Studies	Books › Reference › Foreign Languages
    11291	Portuguese Language Studies	Books › Reference › Foreign Languages
    11292	Russian Language Studies	Books › Reference › Foreign Languages
    11293	Spanish Language Studies	Books › Reference › Foreign Languages
    11294	Speech Pathology	Books › Reference › Foreign Languages
    10095	Almanacs & Yearbooks	Books › Reference
    10096	Atlases & Maps	Books › Reference
    10097	Catalogs & Directories	Books › Reference
    10098	Consumer Guides	Books › Reference
    10099	Dictionaries & Thesauruses	Books › Reference
    10100	Encyclopedias	Books › Reference
    10101	Etiquette	Books › Reference
    10102	Quotations	Books › Reference
    10103	Words & Language	Books › Reference
    10104	Writing Reference	Books › Reference
    10136	Study Aids	Books › Reference
    11085	Reference Manuals	Books › Reference
    9034	Politics & Current Events	Books
    11260	Current Events	Books › Politics & Current Events
    11261	Foreign Policy & International Relations	Books › Politics & Current Events
    11262	Local Government	Books › Politics & Current Events
    11263	National Government	Books › Politics & Current Events
    11264	Political Science	Books › Politics & Current Events
    11265	Public Administration	Books › Politics & Current Events
    11266	World Affairs	Books › Politics & Current Events
    9035	Sports & Outdoors	Books
    10121	Baseball	Books › Sports & Outdoors
    10122	Basketball	Books › Sports & Outdoors
    10123	Coaching	Books › Sports & Outdoors
    10124	Extreme Sports	Books › Sports & Outdoors
    10125	Football	Books › Sports & Outdoors
    10126	Golf	Books › Sports & Outdoors
    10127	Hockey	Books › Sports & Outdoors
    10128	Mountaineering	Books › Sports & Outdoors
    10129	Outdoors	Books › Sports & Outdoors
    10130	Racket Sports	Books › Sports & Outdoors
    10131	Sports Reference	Books › Sports & Outdoors
    10132	Soccer	Books › Sports & Outdoors
    10133	Training	Books › Sports & Outdoors
    10134	Water Sports	Books › Sports & Outdoors
    10135	Winter Sports	Books › Sports & Outdoors
    11054	Boxing	Books › Sports & Outdoors
    11055	Cricket	Books › Sports & Outdoors
    11056	Cycling	Books › Sports & Outdoors
    11057	Equestrian	Books › Sports & Outdoors
    11058	Martial Arts & Self Defense	Books › Sports & Outdoors
    11059	Motor Sports	Books › Sports & Outdoors
    11060	Rugby	Books › Sports & Outdoors
    11061	Running	Books › Sports & Outdoors
    11010	Communications & Media	Books
    11011	Broadcasting	Books › Communications & Media
    11012	Digital Media	Books › Communications & Media
    11013	Journalism	Books › Communications & Media
    11014	Photojournalism	Books › Communications & Media
    11015	Print	Books › Communications & Media
    11016	Speech	Books › Communications & Media
    11017	Writing	Books › Communications & Media
    11086	Kids	Books
    11087	Animals for Kids	Books › Kids
    11088	Basic Concepts for Kids	Books › Kids
    11089	The Alphabet for Kids	Books › Kids › Basic Concepts for Kids
    11090	Bodies for Kids	Books › Kids › Basic Concepts for Kids
    11091	Colors for Kids	Books › Kids › Basic Concepts for Kids
    11092	Counting & Numbers for Kids	Books › Kids › Basic Concepts for Kids
    11093	Dates & Time for Kids	Books › Kids › Basic Concepts for Kids
    11094	Basic Concepts for Kids	Books › Kids › Basic Concepts for Kids
    11095	Money for Kids	Books › Kids › Basic Concepts for Kids
    11096	Opposites for Kids	Books › Kids › Basic Concepts for Kids
    11097	Seasons for Kids	Books › Kids › Basic Concepts for Kids
    11098	Senses & Sensation for Kids	Books › Kids › Basic Concepts for Kids
    11099	Sizes & Shapes for Kids	Books › Kids › Basic Concepts for Kids
    11100	Sounds for Kids	Books › Kids › Basic Concepts for Kids
    11101	Words for Kids	Books › Kids › Basic Concepts for Kids
    11102	Biographies for Kids	Books › Kids
    11103	Jobs & Careers for Kids	Books › Kids
    11104	Computers & Tech for Kids	Books › Kids
    11105	Cooking & Food for Kids	Books › Kids
    11106	Arts & Entertainment for Kids	Books › Kids
    11107	Art for Kids	Books › Kids › Arts & Entertainment for Kids
    11108	Crafts for Kids	Books › Kids › Arts & Entertainment for Kids
    11109	Music for Kids	Books › Kids › Arts & Entertainment for Kids
    11110	Performing Arts for Kids	Books › Kids › Arts & Entertainment for Kids
    11111	Family Stories for Kids	Books › Kids
    11112	Fiction for Kids	Books › Kids
    11113	Action & Adventure Fiction for Kids	Books › Kids › Fiction for Kids
    11114	Animal Fiction for Kids	Books › Kids › Fiction for Kids
    11115	Classics for Kids	Books › Kids › Fiction for Kids
    11116	Comics & Graphic Novels for Kids	Books › Kids › Fiction for Kids
    11117	Culture, Places & People in Kids Fiction	Books › Kids › Fiction for Kids
    11118	Family & Relationships in Kids Fiction	Books › Kids › Fiction for Kids
    11119	Fantasy for Kids	Books › Kids › Fiction for Kids
    11120	Fairy Tales, Myths & Fables for Kids	Books › Kids › Fiction for Kids
    11121	Favorite Characters for Kids	Books › Kids › Fiction for Kids
    11122	Historical Fiction for Kids	Books › Kids › Fiction for Kids
    11123	Holidays & Celebrations in Kids Fiction	Books › Kids › Fiction for Kids
    11124	Monsters & Ghosts in Kids Fiction	Books › Kids › Fiction for Kids
    11125	Mysteries for Kids	Books › Kids › Fiction for Kids
    11126	Nature in Kids Fiction	Books › Kids › Fiction for Kids
    11127	Religious Fiction for Kids	Books › Kids › Fiction for Kids
    11128	Science Fiction for Kids	Books › Kids › Fiction for Kids
    11129	Social Issues in Kids Fiction	Books › Kids › Fiction for Kids
    11130	Sports in Kids Fiction	Books › Kids › Fiction for Kids
    11131	Transportation in Kids Fiction	Books › Kids › Fiction for Kids
    11132	Games & Activities for Kids	Books › Kids
    11133	General Nonfiction for Kids	Books › Kids
    11134	Health for Kids	Books › Kids
    11135	History for Kids	Books › Kids
    11136	Holidays & Celebrations for Kids	Books › Kids
    11137	Birthdays for Kids	Books › Kids › Holidays & Celebrations for Kids
    11138	Christmas for Kids	Books › Kids › Holidays & Celebrations for Kids
    11139	Easter & Lent for Kids	Books › Kids › Holidays & Celebrations for Kids
    11140	Holidays & Celebrations for Kids	Books › Kids › Holidays & Celebrations for Kids
    11141	Halloween for Kids	Books › Kids › Holidays & Celebrations for Kids
    11142	Hanukkah for Kids	Books › Kids › Holidays & Celebrations for Kids
    11143	Holidays & Celebrations for Kids	Books › Kids › Holidays & Celebrations for Kids
    11144	Passover for Kids	Books › Kids › Holidays & Celebrations for Kids
    11145	Patriotic Holidays for Kids	Books › Kids › Holidays & Celebrations for Kids
    11146	Ramadan for Kids	Books › Kids › Holidays & Celebrations for Kids
    11147	Thanksgiving for Kids	Books › Kids › Holidays & Celebrations for Kids
    11148	Valentine’s Day for Kids	Books › Kids › Holidays & Celebrations for Kids
    11149	Humor for Kids	Books › Kids
    11150	Jokes & Riddles for Kids	Books › Kids › Humor for Kids
    11151	Poetry for Kids	Books › Kids
    11152	Learning to Read for Kids	Books › Kids
    11153	Chapter Books for Kids	Books › Kids › Learning to Read for Kids
    11154	Early Reading for Kids	Books › Kids › Learning to Read for Kids
    11155	Intermediate Reading for Kids	Books › Kids › Learning to Read for Kids
    11156	Nursery Rhymes for Kids	Books › Kids
    11157	Government for Kids	Books › Kids
    11158	Reference for Kids	Books › Kids
    11159	Religion for Kids	Books › Kids
    11160	Science & Nature for Kids	Books › Kids
    11161	Social Issues for Kids	Books › Kids
    11162	Social Studies for Kids	Books › Kids
    11163	Sports for Kids	Books › Kids
    11164	Transportation for Kids	Books › Kids
    11165	Young Adult	Books
    11166	Animals for Young Adults	Books › Young Adult
    11167	Biographies for Young Adults	Books › Young Adult
    11168	Jobs & Careers for Young Adults	Books › Young Adult
    11169	Computers & Tech for Young Adults	Books › Young Adult
    11170	Cooking & Food for Young Adults	Books › Young Adult
    11171	Arts & Entertainment for Young Adults	Books › Young Adult
    11172	Art for Young Adults	Books › Young Adult › Arts & Entertainment for Young Adults
    11173	Crafts for Young Adults	Books › Young Adult › Arts & Entertainment for Young Adults
    11174	Music for Young Adults	Books › Young Adult › Arts & Entertainment for Young Adults
    11175	Performing Arts for Young Adults	Books › Young Adult › Arts & Entertainment for Young Adults
    11176	Family Stories for Young Adults	Books › Young Adult
    11177	Fiction for Young Adults	Books › Young Adult
    11178	Action & Adventure Fiction for Young Adults	Books › Young Adult › Fiction for Young Adults
    11179	Animal Fiction for Young Adults	Books › Young Adult › Fiction for Young Adults
    11180	Classics for Young Adults	Books › Young Adult › Fiction for Young Adults
    11181	Comics & Graphic Novels for Young Adults	Books › Young Adult › Fiction for Young Adults
    11182	Culture, Places & People in Young Adult Fiction	Books › Young Adult › Fiction for Young Adults
    11183	Dystopian Fiction for Young Adults	Books › Young Adult › Fiction for Young Adults
    11184	Family & Relationships in Young Adult Fiction	Books › Young Adult › Fiction for Young Adults
    11185	Fantasy for Young Adults	Books › Young Adult › Fiction for Young Adults
    11186	Fairy Tales, Myths & Fables for Young Adults	Books › Young Adult › Fiction for Young Adults
    11187	Favorite Characters for Young Adults	Books › Young Adult › Fiction for Young Adults
    11188	Historical Fiction for Young Adults	Books › Young Adult › Fiction for Young Adults
    11189	Holidays & Celebrations in Young Adult Fiction	Books › Young Adult › Fiction for Young Adults
    11190	Horror, Monsters & Ghosts	Books › Young Adult › Fiction for Young Adults
    11191	Mysteries for Young Adults	Books › Young Adult › Fiction for Young Adults
    11192	Nature in Young Adult Fiction	Books › Young Adult › Fiction for Young Adults
    11193	Religious Fiction for Young Adults	Books › Young Adult › Fiction for Young Adults
    11194	Romance for Young Adults	Books › Young Adult › Fiction for Young Adults
    11195	Science Fiction for Young Adults	Books › Young Adult › Fiction for Young Adults
    11196	Coming of Age Fiction for Young Adults	Books › Young Adult › Fiction for Young Adults
    11197	Sports in Young Adult Fiction	Books › Young Adult › Fiction for Young Adults
    11198	Transportation in Young Adult Fiction	Books › Young Adult › Fiction for Young Adults
    11199	Games & Activities for Young Adults	Books › Young Adult
    11200	General Nonfiction for Young Adults	Books › Young Adult
    11201	Health for Young Adults	Books › Young Adult
    11202	History for Young Adults	Books › Young Adult
    11203	Holidays & Celebrations for Young Adults	Books › Young Adult
    11204	Birthdays for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11205	Christmas for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11206	Easter & Lent for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11207	Holidays & Celebrations for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11208	Halloween for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11209	Hanukkah for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11210	Holidays & Celebrations for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11211	Passover for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11212	Patriotic Holidays for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11213	Ramadan for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11214	Thanksgiving for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11215	Valentine’s Day for Young Adults	Books › Young Adult › Holidays & Celebrations for Young Adults
    11216	Humor for Young Adults	Books › Young Adult
    11217	Jokes & Riddles for Young Adults	Books › Young Adult › Humor for Young Adults
    11218	Poetry for Young Adults	Books › Young Adult
    11219	Politics & Government for Young Adults	Books › Young Adult
    11220	Reference for Young Adults	Books › Young Adult
    11221	Religion for Young Adults	Books › Young Adult
    11222	Science & Nature for Young Adults	Books › Young Adult
    11223	Coming of Age for Young Adults	Books › Young Adult
    11224	Social Studies for Young Adults	Books › Young Adult
    11225	Sports for Young Adults	Books › Young Adult
    11226	Transportation for Young Adults	Books › Young Adult
    11227	Communications & Media	Books
    11228	Military & Warfare	Books
    """#

    // Fitness Music (mediaID: 500, 11 entries)
    private static let fitnessMusicTable = #"""
    500	Fitness Music
    511	Latest Hits	Fitness Music
    512	Throwback Hits	Fitness Music
    513	Upbeat Anthems	Fitness Music
    514	Everything Rock	Fitness Music
    515	Pure Dance	Fitness Music
    516	Hip-Hop/R&B	Fitness Music
    517	Top Country	Fitness Music
    518	Latin Grooves	Fitness Music
    519	Chill Vibes	Fitness Music
    520	K-Pop	Fitness Music
    """#

    // iPod Games (mediaID: 35, 1 entries)
    private static let iPodGamesTable = #"""
    35	iPod Games
    """#

    // iTunes U (mediaID: 40000000, 175 entries)
    private static let iTunesUTable = #"""
    40000000	iTunes U
    40000001	Business & Economics	iTunes U
    40000002	Economics	iTunes U › Business & Economics
    40000003	Finance	iTunes U › Business & Economics
    40000004	Hospitality	iTunes U › Business & Economics
    40000005	Management	iTunes U › Business & Economics
    40000006	Marketing	iTunes U › Business & Economics
    40000007	Personal Finance	iTunes U › Business & Economics
    40000008	Real Estate	iTunes U › Business & Economics
    40000121	Entrepreneurship	iTunes U › Business & Economics
    40000009	Engineering	iTunes U
    40000010	Chemical & Petroleum Engineering	iTunes U › Engineering
    40000011	Civil Engineering	iTunes U › Engineering
    40000012	Computer Science	iTunes U › Engineering
    40000013	Electrical Engineering	iTunes U › Engineering
    40000014	Environmental Engineering	iTunes U › Engineering
    40000015	Mechanical Engineering	iTunes U › Engineering
    40000016	Music, Art, & Design	iTunes U
    40000017	Architecture	iTunes U › Music, Art, & Design
    40000019	Art History	iTunes U › Music, Art, & Design
    40000020	Dance	iTunes U › Music, Art, & Design
    40000021	Film	iTunes U › Music, Art, & Design
    40000022	Design	iTunes U › Music, Art, & Design
    40000023	Interior Design	iTunes U › Music, Art, & Design
    40000024	Music	iTunes U › Music, Art, & Design
    40000025	Theater	iTunes U › Music, Art, & Design
    40000116	Culinary Arts	iTunes U › Music, Art, & Design
    40000117	Fashion	iTunes U › Music, Art, & Design
    40000118	Media Arts	iTunes U › Music, Art, & Design
    40000119	Photography	iTunes U › Music, Art, & Design
    40000120	Visual Art	iTunes U › Music, Art, & Design
    40000026	Health & Medicine	iTunes U
    40000027	Anatomy & Physiology	iTunes U › Health & Medicine
    40000028	Behavioral Science	iTunes U › Health & Medicine
    40000029	Dentistry	iTunes U › Health & Medicine
    40000030	Diet & Nutrition	iTunes U › Health & Medicine
    40000031	Emergency Medicine	iTunes U › Health & Medicine
    40000032	Genetics	iTunes U › Health & Medicine
    40000033	Gerontology	iTunes U › Health & Medicine
    40000034	Health & Exercise Science	iTunes U › Health & Medicine
    40000035	Immunology	iTunes U › Health & Medicine
    40000036	Neuroscience	iTunes U › Health & Medicine
    40000037	Pharmacology & Toxicology	iTunes U › Health & Medicine
    40000038	Psychiatry	iTunes U › Health & Medicine
    40000039	Global Health	iTunes U › Health & Medicine
    40000040	Radiology	iTunes U › Health & Medicine
    40000129	Nursing	iTunes U › Health & Medicine
    40000041	History	iTunes U
    40000042	Ancient History	iTunes U › History
    40000043	Medieval History	iTunes U › History
    40000044	Military History	iTunes U › History
    40000045	Modern History	iTunes U › History
    40000046	African History	iTunes U › History
    40000047	Asia-Pacific History	iTunes U › History
    40000048	European History	iTunes U › History
    40000049	Middle Eastern History	iTunes U › History
    40000050	North American History	iTunes U › History
    40000051	South American History	iTunes U › History
    40000053	Communications & Journalism	iTunes U
    40000122	Broadcasting	iTunes U › Communications & Journalism
    40000123	Digital Media	iTunes U › Communications & Journalism
    40000124	Journalism	iTunes U › Communications & Journalism
    40000125	Photojournalism	iTunes U › Communications & Journalism
    40000126	Print	iTunes U › Communications & Journalism
    40000127	Speech	iTunes U › Communications & Journalism
    40000128	Writing	iTunes U › Communications & Journalism
    40000054	Philosophy	iTunes U
    40000146	Aesthetics	iTunes U › Philosophy
    40000147	Epistemology	iTunes U › Philosophy
    40000148	Ethics	iTunes U › Philosophy
    40000149	Metaphysics	iTunes U › Philosophy
    40000150	Political Philosophy	iTunes U › Philosophy
    40000151	Logic	iTunes U › Philosophy
    40000152	Philosophy of Language	iTunes U › Philosophy
    40000153	Philosophy of Religion	iTunes U › Philosophy
    40000055	Religion & Spirituality	iTunes U
    40000156	Buddhism	iTunes U › Religion & Spirituality
    40000157	Christianity	iTunes U › Religion & Spirituality
    40000158	Comparative Religion	iTunes U › Religion & Spirituality
    40000159	Hinduism	iTunes U › Religion & Spirituality
    40000160	Islam	iTunes U › Religion & Spirituality
    40000161	Judaism	iTunes U › Religion & Spirituality
    40000162	Other Religions	iTunes U › Religion & Spirituality
    40000163	Spirituality	iTunes U › Religion & Spirituality
    40000056	Languages	iTunes U
    40000057	African Languages	iTunes U › Languages
    40000058	Ancient Languages	iTunes U › Languages
    40000061	English	iTunes U › Languages
    40000063	French	iTunes U › Languages
    40000064	German	iTunes U › Languages
    40000065	Italian	iTunes U › Languages
    40000066	Linguistics	iTunes U › Languages
    40000068	Spanish	iTunes U › Languages
    40000069	Speech Pathology	iTunes U › Languages
    40000130	Arabic	iTunes U › Languages
    40000131	Chinese	iTunes U › Languages
    40000132	Hebrew	iTunes U › Languages
    40000133	Hindi	iTunes U › Languages
    40000134	Indigenous Languages	iTunes U › Languages
    40000135	Japanese	iTunes U › Languages
    40000136	Korean	iTunes U › Languages
    40000137	Other Languages	iTunes U › Languages
    40000138	Portuguese	iTunes U › Languages
    40000139	Russian	iTunes U › Languages
    40000173	Dutch	iTunes U › Languages
    40000174	Luxembourgish	iTunes U › Languages
    40000175	Swedish	iTunes U › Languages
    40000176	Norwegian	iTunes U › Languages
    40000177	Finnish	iTunes U › Languages
    40000178	Danish	iTunes U › Languages
    40000179	Polish	iTunes U › Languages
    40000180	Turkish	iTunes U › Languages
    40000181	Flemish	iTunes U › Languages
    40000070	Writing & Literature	iTunes U
    40000071	Anthologies	iTunes U › Writing & Literature
    40000072	Biography	iTunes U › Writing & Literature
    40000073	Classics	iTunes U › Writing & Literature
    40000074	Literary Criticism	iTunes U › Writing & Literature
    40000075	Fiction	iTunes U › Writing & Literature
    40000076	Poetry	iTunes U › Writing & Literature
    40000145	Comparative Literature	iTunes U › Writing & Literature
    40000077	Mathematics	iTunes U
    40000078	Advanced Mathematics	iTunes U › Mathematics
    40000079	Algebra	iTunes U › Mathematics
    40000080	Arithmetic	iTunes U › Mathematics
    40000081	Calculus	iTunes U › Mathematics
    40000082	Geometry	iTunes U › Mathematics
    40000083	Statistics	iTunes U › Mathematics
    40000084	Science	iTunes U
    40000085	Agricultural	iTunes U › Science
    40000086	Astronomy	iTunes U › Science
    40000087	Atmosphere	iTunes U › Science
    40000088	Biology	iTunes U › Science
    40000089	Chemistry	iTunes U › Science
    40000090	Ecology	iTunes U › Science
    40000091	Geography	iTunes U › Science
    40000092	Geology	iTunes U › Science
    40000093	Physics	iTunes U › Science
    40000164	Environment	iTunes U › Science
    40000094	Social Science	iTunes U
    40000098	Psychology	iTunes U › Social Science
    40000099	Social Welfare	iTunes U › Social Science
    40000100	Sociology	iTunes U › Social Science
    40000154	Archaeology	iTunes U › Social Science
    40000155	Anthropology	iTunes U › Social Science
    40000101	Society	iTunes U
    40000103	Asia Pacific Studies	iTunes U › Society
    40000104	European Studies	iTunes U › Society
    40000105	Indigenous Studies	iTunes U › Society
    40000106	Latin & Caribbean Studies	iTunes U › Society
    40000107	Middle Eastern Studies	iTunes U › Society
    40000108	Women's Studies	iTunes U › Society
    40000165	African Studies	iTunes U › Society
    40000166	American Studies	iTunes U › Society
    40000167	Cross-cultural Studies	iTunes U › Society
    40000168	Immigration & Emigration	iTunes U › Society
    40000169	Race & Ethnicity Studies	iTunes U › Society
    40000170	Sexuality Studies	iTunes U › Society
    40000109	Teaching & Learning	iTunes U
    40000110	Curriculum & Teaching	iTunes U › Teaching & Learning
    40000111	Educational Leadership	iTunes U › Teaching & Learning
    40000112	Family & Childcare	iTunes U › Teaching & Learning
    40000113	Learning Resources	iTunes U › Teaching & Learning
    40000114	Psychology & Research	iTunes U › Teaching & Learning
    40000115	Special Education	iTunes U › Teaching & Learning
    40000171	Educational Technology	iTunes U › Teaching & Learning
    40000172	Information/Library Science	iTunes U › Teaching & Learning
    40000140	Law & Politics	iTunes U
    40000095	Law	iTunes U › Law & Politics
    40000096	Political Science	iTunes U › Law & Politics
    40000097	Public Administration	iTunes U › Law & Politics
    40000141	Foreign Policy & International Relations	iTunes U › Law & Politics
    40000142	Local Governments	iTunes U › Law & Politics
    40000143	National Governments	iTunes U › Law & Politics
    40000144	World Affairs	iTunes U › Law & Politics
    """#

    // Mac App Store (mediaID: 39, 41 entries)
    private static let macAppStoreTable = #"""
    39	Mac App Store
    12001	Business	Mac App Store
    12002	Developer Tools	Mac App Store
    12003	Education	Mac App Store
    12004	Entertainment	Mac App Store
    12005	Finance	Mac App Store
    12006	Games	Mac App Store
    12201	Action	Mac App Store › Games
    12202	Adventure	Mac App Store › Games
    12203	Casual	Mac App Store › Games
    12204	Board	Mac App Store › Games
    12205	Card	Mac App Store › Games
    12206	Casino	Mac App Store › Games
    12207	Dice	Mac App Store › Games
    12208	Educational	Mac App Store › Games
    12209	Family	Mac App Store › Games
    12210	Kids	Mac App Store › Games
    12211	Music	Mac App Store › Games
    12212	Puzzle	Mac App Store › Games
    12213	Racing	Mac App Store › Games
    12214	Roleplaying	Mac App Store › Games
    12215	Simulation	Mac App Store › Games
    12216	Sports	Mac App Store › Games
    12217	Strategy	Mac App Store › Games
    12218	Trivia	Mac App Store › Games
    12219	Word	Mac App Store › Games
    12007	Health & Fitness	Mac App Store
    12008	Lifestyle	Mac App Store
    12010	Medical	Mac App Store
    12011	Music	Mac App Store
    12012	News	Mac App Store
    12013	Photography	Mac App Store
    12014	Productivity	Mac App Store
    12015	Reference	Mac App Store
    12016	Social Networking	Mac App Store
    12017	Sports	Mac App Store
    12018	Travel	Mac App Store
    12019	Utilities	Mac App Store
    12020	Video	Mac App Store
    12021	Weather	Mac App Store
    12022	Graphics & Design	Mac App Store
    """#

    // Movies (mediaID: 33, 35 entries)
    private static let moviesTable = #"""
    33	Movies
    4401	Action & Adventure	Movies
    4402	Anime	Movies
    4403	Classics	Movies
    4404	Comedy	Movies
    4405	Documentary	Movies
    4406	Drama	Movies
    4407	Foreign	Movies
    4408	Horror	Movies
    4409	Independent	Movies
    4410	Kids & Family	Movies
    4411	Musicals	Movies
    4412	Romance	Movies
    4413	Sci-Fi & Fantasy	Movies
    4414	Short Films	Movies
    4415	Special Interest	Movies
    4416	Thriller	Movies
    4417	Sports	Movies
    4418	Western	Movies
    4419	Urban	Movies
    4420	Holiday	Movies
    4421	Made for TV	Movies
    4422	Concert Films	Movies
    4423	Music Documentaries	Movies
    4424	Music Feature Films	Movies
    4425	Japanese Cinema	Movies
    4426	Jidaigeki	Movies
    4427	Tokusatsu	Movies
    4428	Korean Cinema	Movies
    4429	Russian	Movies
    4430	Turkish	Movies
    4431	Bollywood	Movies
    4432	Regional Indian	Movies
    4433	Middle Eastern	Movies
    4434	African	Movies
    """#

    // Music (mediaID: 34, 526 entries)
    private static let musicTable = #"""
    34	Music
    2	Blues	Music
    1007	Chicago Blues	Music › Blues
    1009	Classic Blues	Music › Blues
    1010	Contemporary Blues	Music › Blues
    1011	Country Blues	Music › Blues
    1012	Delta Blues	Music › Blues
    1013	Electric Blues	Music › Blues
    1210	Acoustic Blues	Music › Blues
    3	Comedy	Music
    1167	Novelty	Music › Comedy
    1171	Standup Comedy	Music › Comedy
    4	Children's Music	Music
    1014	Lullabies	Music › Children's Music
    1015	Sing-Along	Music › Children's Music
    1016	Stories	Music › Children's Music
    5	Classical	Music
    9	Opera	Music › Classical
    1017	Avant-Garde	Music › Classical
    1018	Baroque Era	Music › Classical
    1019	Chamber Music	Music › Classical
    50000176	Sonata	Music › Classical › Chamber Music
    50000177	String Quartet	Music › Classical › Chamber Music
    1020	Chant	Music › Classical
    1021	Choral	Music › Classical
    1022	Classical Crossover	Music › Classical
    1023	Early Music	Music › Classical
    1024	Impressionist	Music › Classical
    1025	Medieval Era	Music › Classical
    1026	Minimalism	Music › Classical
    1027	Modern Era	Music › Classical
    1028	Opera	Music › Classical
    1029	Orchestral	Music › Classical
    50000172	Concerto Grosso	Music › Classical › Orchestral
    50000173	Concerto	Music › Classical › Orchestral
    50000174	Symphony	Music › Classical › Orchestral
    50000175	Tone Poem	Music › Classical › Orchestral
    1030	Renaissance	Music › Classical
    50000212	Meistergesang	Music › Classical › Renaissance
    50000213	Prima Pratica	Music › Classical › Renaissance
    1031	Romantic Era	Music › Classical
    1032	Wedding Music	Music › Classical
    1211	High Classical	Music › Classical
    100001	Art Song	Music › Classical
    100002	Brass & Woodwinds	Music › Classical
    100003	Solo Instrumental	Music › Classical
    50000178	Fantasy	Music › Classical › Solo Instrumental
    50000179	Nocturne	Music › Classical › Solo Instrumental
    100004	Contemporary Era	Music › Classical
    100005	Oratorio	Music › Classical
    100006	Cantata	Music › Classical
    100007	Electronic	Music › Classical
    100008	Sacred	Music › Classical
    100009	Guitar	Music › Classical
    100010	Piano	Music › Classical
    100011	Violin	Music › Classical
    100012	Cello	Music › Classical
    100013	Percussion	Music › Classical
    50000166	Experimental Classical	Music › Classical
    50000170	Electroacoustic	Music › Classical › Experimental Classical
    50000171	Music Theatre	Music › Classical › Experimental Classical
    50000167	Stage Works	Music › Classical
    50000180	Opera	Music › Classical › Stage Works
    50000181	Ballet	Music › Classical › Stage Works
    50000168	Vocal Music	Music › Classical
    50000182	Cantata	Music › Classical › Vocal Music
    50000183	Art Song	Music › Classical › Vocal Music
    50000184	Chant	Music › Classical › Vocal Music
    50000185	Choral	Music › Classical › Vocal Music
    50000186	Oratorio	Music › Classical › Vocal Music
    50000187	Sacred	Music › Classical › Vocal Music
    50000188	Passion	Music › Classical › Vocal Music
    50000189	Mass	Music › Classical › Vocal Music
    50000190	Lied	Music › Classical › Vocal Music
    50000191	Polyphony	Music › Classical › Vocal Music
    50000192	Gregorian Chant	Music › Classical › Vocal Music
    50000193	Chanson	Music › Classical › Vocal Music
    50000194	Air de Cours	Music › Classical › Vocal Music
    50000195	English Ayre	Music › Classical › Vocal Music
    50000196	Concert Aria	Music › Classical › Vocal Music
    50000197	Carol	Music › Classical › Vocal Music
    50000169	Film Music	Music › Classical
    50000198	Video Game	Music › Classical › Film Music
    50000199	Original Score	Music › Classical › Film Music
    50000200	Medieval	Music › Classical
    50000207	Ars Nova	Music › Classical › Medieval
    50000208	Ars Antiqua	Music › Classical › Medieval
    50000209	Minnesang	Music › Classical › Medieval
    50000210	Troubadour Music	Music › Classical › Medieval
    50000211	Trouvère Music	Music › Classical › Medieval
    50000201	Baroque	Music › Classical
    50000214	French Baroque	Music › Classical › Baroque
    50000215	Seconda Pratica	Music › Classical › Baroque
    50000202	Classical	Music › Classical
    50000216	First Viennese School	Music › Classical › Classical
    50000203	Romantic	Music › Classical
    50000217	Early Romantic	Music › Classical › Romantic
    50000218	Late Romantic	Music › Classical › Romantic
    50000219	Nationalism	Music › Classical › Romantic
    50000220	Bel Canto	Music › Classical › Romantic
    50000204	Early 20th Century	Music › Classical
    50000221	Modernism	Music › Classical › Early 20th Century
    50000222	Impressionism	Music › Classical › Early 20th Century
    50000223	Expressionism	Music › Classical › Early 20th Century
    50000224	Neoclassicism	Music › Classical › Early 20th Century
    50000225	Second Viennese School	Music › Classical › Early 20th Century
    50000226	Serialism	Music › Classical › Early 20th Century
    50000227	Dodecaphony	Music › Classical › Early 20th Century
    50000228	Musique concrète	Music › Classical › Early 20th Century
    50000205	Late 20th Century	Music › Classical
    50000229	Avant-Garde	Music › Classical › Late 20th Century
    50000230	Post-modernism	Music › Classical › Late 20th Century
    50000231	New Simplicity	Music › Classical › Late 20th Century
    50000232	New Complexity	Music › Classical › Late 20th Century
    50000233	Music Theatre	Music › Classical › Late 20th Century
    50000234	Spectral Music	Music › Classical › Late 20th Century
    50000206	21st Century	Music › Classical
    50000235	Minimalism	Music › Classical › 21st Century
    50000236	PostMinimalism	Music › Classical › 21st Century
    50000237	Eclecticism	Music › Classical › 21st Century
    50000238	Polystylism	Music › Classical › 21st Century
    6	Country	Music
    1033	Alternative Country	Music › Country
    1034	Americana	Music › Country
    1035	Bluegrass	Music › Country
    1036	Contemporary Bluegrass	Music › Country
    1037	Contemporary Country	Music › Country
    1038	Country Gospel	Music › Country
    1039	Honky Tonk	Music › Country
    1040	Outlaw Country	Music › Country
    1041	Traditional Bluegrass	Music › Country
    1042	Traditional Country	Music › Country
    1043	Urban Cowboy	Music › Country
    1294	Thai Country	Music › Country
    50000130	Country Hip-Hop/Rap	Music › Country
    7	Electronic	Music
    1056	Ambient	Music › Electronic
    1057	Downtempo	Music › Electronic
    1058	Electronica	Music › Electronic
    1060	IDM/Experimental	Music › Electronic
    1061	Industrial	Music › Electronic
    100014	Dubstep	Music › Electronic
    100015	Bass	Music › Electronic
    100100	Levant Electronic	Music › Electronic
    100101	Electro-Cha'abi	Music › Electronic
    100102	Maghreb Electronic	Music › Electronic
    8	Holiday	Music
    1079	Chanukah	Music › Holiday
    1080	Christmas	Music › Holiday
    1081	Christmas: Children's	Music › Holiday
    1082	Christmas: Classic	Music › Holiday
    1083	Christmas: Classical	Music › Holiday
    1084	Christmas: Jazz	Music › Holiday
    1085	Christmas: Modern	Music › Holiday
    1086	Christmas: Pop	Music › Holiday
    1087	Christmas: R&B	Music › Holiday
    1088	Christmas: Religious	Music › Holiday
    1089	Christmas: Rock	Music › Holiday
    1090	Easter	Music › Holiday
    1091	Halloween	Music › Holiday
    1092	Holiday: Other	Music › Holiday
    1093	Thanksgiving	Music › Holiday
    100106	Christmas: Country	Music › Holiday
    10	Singer/Songwriter	Music
    1062	Alternative Folk	Music › Singer/Songwriter
    1063	Contemporary Folk	Music › Singer/Songwriter
    1064	Contemporary Singer/Songwriter	Music › Singer/Songwriter
    1065	Folk-Rock	Music › Singer/Songwriter
    1066	New Acoustic	Music › Singer/Songwriter
    1067	Traditional Folk	Music › Singer/Songwriter
    11	Jazz	Music
    1052	Big Band	Music › Jazz
    1053	Bop	Music › Jazz
    1106	Avant-Garde Jazz	Music › Jazz
    1107	Contemporary Jazz	Music › Jazz
    1108	Crossover Jazz	Music › Jazz
    1109	Dixieland	Music › Jazz
    1110	Fusion	Music › Jazz
    1111	Latin Jazz	Music › Jazz
    1112	Mainstream Jazz	Music › Jazz
    1113	Ragtime	Music › Jazz
    1114	Smooth Jazz	Music › Jazz
    1175	Vocal Jazz	Music › Jazz
    1207	Hard Bop	Music › Jazz
    1208	Trad Jazz	Music › Jazz
    1209	Cool Jazz	Music › Jazz
    50000160	Ethio Jazz	Music › Jazz
    12	Latin	Music
    1115	Latin Jazz	Music › Latin
    1116	Contemporary Latin	Music › Latin
    1117	Pop Latino	Music › Latin
    1118	Raíces	Music › Latin
    1119	Urbano latino	Music › Latin
    1120	Baladas y Boleros	Music › Latin
    1121	Rock y Alternativo	Music › Latin
    1123	Música Mexicana	Music › Latin
    1124	Música tropical	Music › Latin
    13	New Age	Music
    1125	Environmental	Music › New Age
    1126	Healing	Music › New Age
    1127	Meditation	Music › New Age
    1128	Nature	Music › New Age
    1129	Relaxation	Music › New Age
    1130	Travel	Music › New Age
    100021	Yoga	Music › New Age
    14	Pop	Music
    51	K-Pop	Music › Pop
    1131	Adult Contemporary	Music › Pop
    1132	Britpop	Music › Pop
    1133	Pop/Rock	Music › Pop
    1134	Soft Rock	Music › Pop
    1135	Teen Pop	Music › Pop
    1250	C-Pop	Music › Pop
    1251	Cantopop/HK-Pop	Music › Pop
    1252	Korean Folk-Pop	Music › Pop
    1253	Mandopop	Music › Pop
    1254	Tai-Pop	Music › Pop
    1255	Malaysian Pop	Music › Pop
    1256	Pinoy Pop	Music › Pop
    1257	Original Pilipino Music	Music › Pop
    1258	Manilla Sound	Music › Pop
    1259	Indo Pop	Music › Pop
    1260	Thai Pop	Music › Pop
    1293	Oldies	Music › Pop
    100022	Tribute	Music › Pop
    100023	Shows	Music › Pop
    100069	Turkish Pop	Music › Pop
    100076	Pop in Russian	Music › Pop
    100088	Levant Pop	Music › Pop
    100089	Iraqi Pop	Music › Pop
    100090	Egyptian Pop	Music › Pop
    100091	Maghreb Pop	Music › Pop
    100092	Khaleeji Pop	Music › Pop
    50000133	Deutschpop	Music › Pop
    50000163	T-Pop	Music › Pop
    15	R&B/Soul	Music
    1136	Contemporary R&B	Music › R&B/Soul
    1137	Disco	Music › R&B/Soul
    1138	Doo Wop	Music › R&B/Soul
    1139	Funk	Music › R&B/Soul
    1140	Motown	Music › R&B/Soul
    1141	Neo-Soul	Music › R&B/Soul
    1142	Quiet Storm	Music › R&B/Soul
    1143	Soul	Music › R&B/Soul
    16	Soundtrack	Music
    1165	Foreign Cinema	Music › Soundtrack
    1166	Musicals	Music › Soundtrack
    1168	Original Score	Music › Soundtrack
    1169	Soundtrack	Music › Soundtrack
    1172	TV Soundtrack	Music › Soundtrack
    1288	Sound Effects	Music › Soundtrack
    100032	Video Game	Music › Soundtrack
    17	Dance	Music
    1044	Breakbeat	Music › Dance
    1045	Exercise	Music › Dance
    1046	Garage	Music › Dance
    1047	Hardcore	Music › Dance
    1048	House	Music › Dance
    1049	Jungle/Drum'n'bass	Music › Dance
    1050	Techno	Music › Dance
    1051	Trance	Music › Dance
    100105	Maghreb Dance	Music › Dance
    18	Hip-Hop/Rap	Music
    1068	Alternative Rap	Music › Hip-Hop/Rap
    1069	Dirty South	Music › Hip-Hop/Rap
    1070	East Coast Rap	Music › Hip-Hop/Rap
    1071	Gangsta Rap	Music › Hip-Hop/Rap
    1072	Hardcore Rap	Music › Hip-Hop/Rap
    1073	Hip-Hop	Music › Hip-Hop/Rap
    1074	Latin Rap	Music › Hip-Hop/Rap
    1075	Old School Rap	Music › Hip-Hop/Rap
    1076	Rap	Music › Hip-Hop/Rap
    1077	Underground Rap	Music › Hip-Hop/Rap
    1078	West Coast Rap	Music › Hip-Hop/Rap
    1241	Chinese Hip-Hop	Music › Hip-Hop/Rap
    1242	Korean Hip-Hop	Music › Hip-Hop/Rap
    100016	UK Hip-Hop	Music › Hip-Hop/Rap
    100072	Turkish Hip-Hop/Rap	Music › Hip-Hop/Rap
    100078	Hip-Hop in Russian	Music › Hip-Hop/Rap
    100093	Levant Hip-Hop	Music › Hip-Hop/Rap
    100094	Egyptian Hip-Hop	Music › Hip-Hop/Rap
    100095	Maghreb Hip-Hop	Music › Hip-Hop/Rap
    100096	Khaleeji Hip-Hop	Music › Hip-Hop/Rap
    50000136	Deutschrap	Music › Hip-Hop/Rap
    50000154	Ghanaian Drill	Music › Hip-Hop/Rap
    50000157	South African Hip-Hop	Music › Hip-Hop/Rap
    19	Worldwide	Music
    1179	Cajun	Music › Worldwide
    1180	Celtic	Music › Worldwide
    1181	Celtic Folk	Music › Worldwide
    1182	Contemporary Celtic	Music › Worldwide
    1184	Drinking Songs	Music › Worldwide
    1186	Japanese Pop	Music › Worldwide
    1187	Klezmer	Music › Worldwide
    1188	Polka	Music › Worldwide
    1189	Traditional Celtic	Music › Worldwide
    1190	Worldbeat	Music › Worldwide
    1191	Zydeco	Music › Worldwide
    1195	Caribbean	Music › Worldwide
    1196	South America	Music › Worldwide
    1198	North America	Music › Worldwide
    1199	Hawaii	Music › Worldwide
    1200	Australia	Music › Worldwide
    1201	Japan	Music › Worldwide
    1202	France	Music › Worldwide
    1204	Asia	Music › Worldwide
    1205	Europe	Music › Worldwide
    1206	South Africa	Music › Worldwide
    1271	Dini	Music › Worldwide
    1274	Dangdut	Music › Worldwide
    1275	Indonesian Religious	Music › Worldwide
    1276	Calypso	Music › Worldwide
    1277	Soca	Music › Worldwide
    1282	Farsi	Music › Worldwide
    1283	Israeli	Music › Worldwide
    1295	Flamenco	Music › Worldwide
    1296	Tango	Music › Worldwide
    1297	Fado	Music › Worldwide
    1298	Iberia	Music › Worldwide
    20	Alternative	Music
    1001	College Rock	Music › Alternative
    1002	Goth Rock	Music › Alternative
    1003	Grunge	Music › Alternative
    1004	Indie Rock	Music › Alternative
    1005	New Wave	Music › Alternative
    1006	Punk	Music › Alternative
    1230	Chinese Alt	Music › Alternative
    1231	Korean Indie	Music › Alternative
    100018	EMO	Music › Alternative
    100019	Pop Punk	Music › Alternative
    100020	Indie Pop	Music › Alternative
    100071	Turkish Alternative	Music › Alternative
    100097	Indie Levant	Music › Alternative
    100098	Indie Egyptian	Music › Alternative
    100099	Indie Maghreb	Music › Alternative
    21	Rock	Music
    1144	Adult Alternative	Music › Rock
    1145	American Trad Rock	Music › Rock
    1146	Arena Rock	Music › Rock
    1147	Blues-Rock	Music › Rock
    1148	British Invasion	Music › Rock
    1149	Death Metal/Black Metal	Music › Rock
    1150	Glam Rock	Music › Rock
    1151	Hair Metal	Music › Rock
    1152	Hard Rock	Music › Rock
    1153	Metal	Music › Rock
    1154	Jam Bands	Music › Rock
    1155	Prog-Rock/Art Rock	Music › Rock
    1156	Psychedelic	Music › Rock
    1157	Rock & Roll	Music › Rock
    1158	Rockabilly	Music › Rock
    1159	Roots Rock	Music › Rock
    1160	Singer/Songwriter	Music › Rock
    1161	Southern Rock	Music › Rock
    1162	Surf	Music › Rock
    1163	Tex-Mex	Music › Rock
    1248	Chinese Rock	Music › Rock
    1249	Korean Rock	Music › Rock
    100070	Turkish Rock	Music › Rock
    100077	Rock in Russian	Music › Rock
    22	Christian	Music
    1094	CCM	Music › Christian
    1095	Christian Metal	Music › Christian
    1096	Christian Pop	Music › Christian
    1097	Christian Rap	Music › Christian
    1098	Christian Rock	Music › Christian
    1099	Classic Christian	Music › Christian
    1100	Contemporary Gospel	Music › Christian
    1101	Gospel	Music › Christian
    1103	Praise & Worship	Music › Christian
    1104	Southern Gospel	Music › Christian
    1105	Traditional Gospel	Music › Christian
    23	Vocal	Music
    1173	Standards	Music › Vocal
    1174	Traditional Pop	Music › Vocal
    1176	Vocal Pop	Music › Vocal
    1261	Trot	Music › Vocal
    24	Reggae	Music
    1183	Modern Dancehall	Music › Reggae
    1192	Roots Reggae	Music › Reggae
    1193	Dub	Music › Reggae
    1194	Ska	Music › Reggae
    100017	Lovers Rock	Music › Reggae
    25	Easy Listening	Music
    1054	Lounge	Music › Easy Listening
    1055	Swing	Music › Easy Listening
    27	J-Pop	Music
    28	Enka	Music
    29	Anime	Music
    30	Kayokyoku	Music
    50	Fitness & Workout	Music
    52	Karaoke	Music
    53	Instrumental	Music
    1122	Brazilian	Music
    1220	Axé	Music › Brazilian
    1221	Bossa Nova	Music › Brazilian
    1222	Choro	Music › Brazilian
    1223	Forró	Music › Brazilian
    1224	Frevo	Music › Brazilian
    1225	MPB	Music › Brazilian
    1226	Pagode	Music › Brazilian
    1227	Samba	Music › Brazilian
    1228	Sertanejo	Music › Brazilian
    1229	Baile Funk	Music › Brazilian
    1197	Arabic	Music
    1284	Khaleeji	Music › Arabic
    100082	Khaleeji Jalsat	Music › Arabic › Khaleeji
    100083	Khaleeji Shailat	Music › Arabic › Khaleeji
    1285	North African	Music › Arabic
    1286	Arabic Pop	Music › Arabic
    1287	Islamic	Music › Arabic
    100079	Levant	Music › Arabic
    100080	Dabke	Music › Arabic › Levant
    100081	Maghreb Rai	Music › Arabic
    1203	African	Music
    41	Alte	Music › African
    42	Amapiano	Music › African
    43	Afro-folk	Music › African
    44	Afro-fusion	Music › African
    45	African Dancehall	Music › African
    46	African Reggae	Music › African
    1177	Afro-Beat	Music › African
    1178	Afro-Pop	Music › African
    1281	Afrikaans	Music › African
    100049	Afro House	Music › African
    100050	Afro Soul	Music › African
    100051	Afrobeats	Music › African
    100052	Benga	Music › African
    100053	Bongo-Flava	Music › African
    100054	Coupé-Décalé	Music › African
    100055	Gqom	Music › African
    100056	Highlife	Music › African
    100057	Kuduro	Music › African
    100058	Kizomba	Music › African
    100059	Kwaito	Music › African
    100060	Mbalax	Music › African
    100061	Ndombolo	Music › African
    100062	Shangaan Electro	Music › African
    100063	Soukous	Music › African
    100064	Taarab	Music › African
    100065	Zouglou	Music › African
    100073	Maskandi	Music › African
    50000139	Genge	Music › African
    50000142	Chimurenga	Music › African
    50000145	Fuji	Music › African
    50000148	Kwassa	Music › African
    50000151	Mapouka	Music › African
    1232	Chinese	Music
    1233	Chinese Classical	Music › Chinese
    1234	Chinese Flute	Music › Chinese
    1235	Chinese Opera	Music › Chinese
    1236	Chinese Orchestral	Music › Chinese
    1237	Chinese Regional Folk	Music › Chinese
    1238	Chinese Strings	Music › Chinese
    1239	Taiwanese Folk	Music › Chinese
    1240	Tibetan Native Music	Music › Chinese
    1243	Korean	Music
    1244	Korean Classical	Music › Korean
    1245	Korean Trad Song	Music › Korean
    1246	Korean Trad Instrumental	Music › Korean
    1247	Korean Trad Theater	Music › Korean
    1262	Indian	Music
    1185	Indian Pop	Music › Indian
    1263	Bollywood	Music › Indian
    1266	Regional Indian	Music › Indian
    1264	Tamil	Music › Indian › Regional Indian
    1265	Telugu	Music › Indian › Regional Indian
    100035	Malayalam	Music › Indian › Regional Indian
    100036	Kannada	Music › Indian › Regional Indian
    100037	Marathi	Music › Indian › Regional Indian
    100038	Gujarati	Music › Indian › Regional Indian
    100039	Assamese	Music › Indian › Regional Indian
    100040	Bhojpuri	Music › Indian › Regional Indian
    100041	Haryanvi	Music › Indian › Regional Indian
    100042	Odia	Music › Indian › Regional Indian
    100043	Rajasthani	Music › Indian › Regional Indian
    100044	Urdu	Music › Indian › Regional Indian
    100045	Punjabi	Music › Indian › Regional Indian
    100033	Punjabi Pop	Music › Indian › Regional Indian › Punjabi
    100046	Bengali	Music › Indian › Regional Indian
    100034	Rabindra Sangeet	Music › Indian › Regional Indian › Bengali
    1267	Devotional & Spiritual	Music › Indian
    1268	Sufi	Music › Indian
    1269	Indian Classical	Music › Indian
    100047	Carnatic Classical	Music › Indian › Indian Classical
    100048	Hindustani Classical	Music › Indian › Indian Classical
    1278	Ghazals	Music › Indian
    1279	Indian Folk	Music › Indian
    1289	Folk	Music
    100103	Iraqi Folk	Music › Folk
    100104	Khaleeji Folk	Music › Folk
    1290	Orchestral	Music
    1291	Marching	Music
    1299	Russian	Music
    1270	Chanson in Russian	Music › Russian
    100074	Romance in Russian	Music › Russian
    100075	Bard in Russian	Music › Russian
    1300	Turkish	Music
    1272	Halk	Music › Turkish
    1273	Sanat	Music › Turkish
    1280	Arabesque	Music › Turkish
    100066	Özgün	Music › Turkish
    100067	Fantezi	Music › Turkish
    100068	Religious	Music › Turkish
    100000	Inspirational	Music
    100024	Cuban	Music
    100025	Mambo	Music › Cuban
    100026	Chachacha	Music › Cuban
    100027	Guajira	Music › Cuban
    100028	Son	Music › Cuban
    100029	Bolero	Music › Cuban
    100030	Guaracha	Music › Cuban
    100031	Timba	Music › Cuban
    100084	Tarab	Music
    100085	Iraqi Tarab	Music › Tarab
    100086	Egyptian Tarab	Music › Tarab
    100087	Khaleeji Tarab	Music › Tarab
    100107	Hörspiele	Music
    50000061	Spoken Word	Music
    50000063	Disney	Music
    50000064	French Pop	Music
    50000066	German Pop	Music
    50000068	German Folk	Music
    50000121	Jewish Music	Music
    50000124	Jewish Holidays	Music › Jewish Music
    50000127	Klezmer	Music › Jewish Music
    """#

    // Music Videos (mediaID: 31, 521 entries)
    private static let musicVideosTable = #"""
    31	Music Videos
    1602	Blues	Music Videos
    1737	Acoustic Blues	Music Videos › Blues
    1738	Chicago Blues	Music Videos › Blues
    1739	Classic Blues	Music Videos › Blues
    1740	Contemporary Blues	Music Videos › Blues
    1741	Country Blues	Music Videos › Blues
    1742	Delta Blues	Music Videos › Blues
    1743	Electric Blues	Music Videos › Blues
    1603	Comedy	Music Videos
    1773	Novelty	Music Videos › Comedy
    1774	Standup Comedy	Music Videos › Comedy
    1604	Children's Music	Music Videos
    1744	Lullabies	Music Videos › Children's Music
    1745	Sing-Along	Music Videos › Children's Music
    1746	Stories	Music Videos › Children's Music
    1605	Classical	Music Videos
    1337	Piano	Music Videos › Classical
    1609	Opera	Music Videos › Classical
    1682	High Classical	Music Videos › Classical
    1758	Avant-Garde	Music Videos › Classical
    1759	Baroque Era	Music Videos › Classical
    1760	Chamber Music	Music Videos › Classical
    50000249	Sonata	Music Videos › Classical › Chamber Music
    50000250	String Quartet	Music Videos › Classical › Chamber Music
    1761	Chant	Music Videos › Classical
    1762	Choral	Music Videos › Classical
    1763	Classical Crossover	Music Videos › Classical
    1764	Early Music	Music Videos › Classical
    1765	Impressionist	Music Videos › Classical
    1766	Medieval Era	Music Videos › Classical
    1767	Minimalism	Music Videos › Classical
    1768	Modern Era	Music Videos › Classical
    1769	Orchestral	Music Videos › Classical
    50000245	Concerto Grosso	Music Videos › Classical › Orchestral
    50000246	Concerto	Music Videos › Classical › Orchestral
    50000247	Symphony	Music Videos › Classical › Orchestral
    50000248	Tone Poem	Music Videos › Classical › Orchestral
    1770	Renaissance	Music Videos › Classical
    50000285	Meistergesang	Music Videos › Classical › Renaissance
    50000286	Prima Pratica	Music Videos › Classical › Renaissance
    1771	Romantic Era	Music Videos › Classical
    1772	Wedding Music	Music Videos › Classical
    1928	Art Song	Music Videos › Classical
    1929	Brass & Woodwinds	Music Videos › Classical
    1930	Solo Instrumental	Music Videos › Classical
    50000251	Fantasy	Music Videos › Classical › Solo Instrumental
    50000252	Nocturne	Music Videos › Classical › Solo Instrumental
    1931	Contemporary Era	Music Videos › Classical
    1932	Oratorio	Music Videos › Classical
    1933	Cantata	Music Videos › Classical
    1934	Electronic	Music Videos › Classical
    1935	Sacred	Music Videos › Classical
    1936	Guitar	Music Videos › Classical
    1938	Violin	Music Videos › Classical
    1939	Cello	Music Videos › Classical
    1940	Percussion	Music Videos › Classical
    50000239	Experimental Classical	Music Videos › Classical
    50000243	Electroacoustic	Music Videos › Classical › Experimental Classical
    50000244	Music Theatre	Music Videos › Classical › Experimental Classical
    50000240	Stage Works	Music Videos › Classical
    50000253	Opera	Music Videos › Classical › Stage Works
    50000254	Ballet	Music Videos › Classical › Stage Works
    50000241	Vocal Music	Music Videos › Classical
    50000255	Cantata	Music Videos › Classical › Vocal Music
    50000256	Art Song	Music Videos › Classical › Vocal Music
    50000257	Chant	Music Videos › Classical › Vocal Music
    50000258	Choral	Music Videos › Classical › Vocal Music
    50000259	Oratorio	Music Videos › Classical › Vocal Music
    50000260	Sacred	Music Videos › Classical › Vocal Music
    50000261	Passion	Music Videos › Classical › Vocal Music
    50000262	Mass	Music Videos › Classical › Vocal Music
    50000263	Lied	Music Videos › Classical › Vocal Music
    50000264	Polyphony	Music Videos › Classical › Vocal Music
    50000265	Gregorian Chant	Music Videos › Classical › Vocal Music
    50000266	Chanson	Music Videos › Classical › Vocal Music
    50000267	Air de Cours	Music Videos › Classical › Vocal Music
    50000268	English Ayre	Music Videos › Classical › Vocal Music
    50000269	Concert Aria	Music Videos › Classical › Vocal Music
    50000270	Carol	Music Videos › Classical › Vocal Music
    50000242	Film Music	Music Videos › Classical
    50000271	Video Game	Music Videos › Classical › Film Music
    50000272	Original Score	Music Videos › Classical › Film Music
    50000273	Medieval	Music Videos › Classical
    50000280	Ars Nova	Music Videos › Classical › Medieval
    50000281	Ars Antiqua	Music Videos › Classical › Medieval
    50000282	Minnesang	Music Videos › Classical › Medieval
    50000283	Troubadour Music	Music Videos › Classical › Medieval
    50000284	Trouvère Music	Music Videos › Classical › Medieval
    50000274	Baroque	Music Videos › Classical
    50000287	French Baroque	Music Videos › Classical › Baroque
    50000288	Seconda Pratica	Music Videos › Classical › Baroque
    50000275	Classical	Music Videos › Classical
    50000289	First Viennese School	Music Videos › Classical › Classical
    50000276	Romantic	Music Videos › Classical
    50000290	Early Romantic	Music Videos › Classical › Romantic
    50000291	Late Romantic	Music Videos › Classical › Romantic
    50000292	Nationalism	Music Videos › Classical › Romantic
    50000293	Bel Canto	Music Videos › Classical › Romantic
    50000277	Early 20th Century	Music Videos › Classical
    50000294	Modernism	Music Videos › Classical › Early 20th Century
    50000295	Impressionism	Music Videos › Classical › Early 20th Century
    50000296	Expressionism	Music Videos › Classical › Early 20th Century
    50000297	Neoclassicism	Music Videos › Classical › Early 20th Century
    50000298	Second Viennese School	Music Videos › Classical › Early 20th Century
    50000299	Serialism	Music Videos › Classical › Early 20th Century
    50000300	Dodecaphony	Music Videos › Classical › Early 20th Century
    50000301	Musique concrète	Music Videos › Classical › Early 20th Century
    50000278	Late 20th Century	Music Videos › Classical
    50000302	Avant-Garde	Music Videos › Classical › Late 20th Century
    50000303	Post-modernism	Music Videos › Classical › Late 20th Century
    50000304	New Simplicity	Music Videos › Classical › Late 20th Century
    50000305	New Complexity	Music Videos › Classical › Late 20th Century
    50000306	Music Theatre	Music Videos › Classical › Late 20th Century
    50000307	Spectral Music	Music Videos › Classical › Late 20th Century
    50000279	21st Century	Music Videos › Classical
    50000308	Minimalism	Music Videos › Classical › 21st Century
    50000309	PostMinimalism	Music Videos › Classical › 21st Century
    50000310	Eclecticism	Music Videos › Classical › 21st Century
    50000311	Polystylism	Music Videos › Classical › 21st Century
    1606	Country	Music Videos
    1724	Thai Country	Music Videos › Country
    1775	Alternative Country	Music Videos › Country
    1776	Americana	Music Videos › Country
    1777	Bluegrass	Music Videos › Country
    1778	Contemporary Bluegrass	Music Videos › Country
    1779	Contemporary Country	Music Videos › Country
    1780	Country Gospel	Music Videos › Country
    1781	Honky Tonk	Music Videos › Country
    1782	Outlaw Country	Music Videos › Country
    1783	Traditional Bluegrass	Music Videos › Country
    1784	Traditional Country	Music Videos › Country
    1785	Urban Cowboy	Music Videos › Country
    50000131	Country Hip-Hop/Rap	Music Videos › Country
    1607	Electronic	Music Videos
    1796	Ambient	Music Videos › Electronic
    1797	Downtempo	Music Videos › Electronic
    1798	Electronica	Music Videos › Electronic
    1799	IDM/Experimental	Music Videos › Electronic
    1800	Industrial	Music Videos › Electronic
    1941	Dubstep	Music Videos › Electronic
    1942	Bass	Music Videos › Electronic
    2027	Levant Electronic	Music Videos › Electronic
    2028	Electro-Cha'abi	Music Videos › Electronic
    2029	Maghreb Electronic	Music Videos › Electronic
    1608	Holiday	Music Videos
    1812	Chanukah	Music Videos › Holiday
    1813	Christmas	Music Videos › Holiday
    1814	Christmas: Children's	Music Videos › Holiday
    1815	Christmas: Classic	Music Videos › Holiday
    1816	Christmas: Classical	Music Videos › Holiday
    1817	Christmas: Jazz	Music Videos › Holiday
    1818	Christmas: Modern	Music Videos › Holiday
    1819	Christmas: Pop	Music Videos › Holiday
    1820	Christmas: R&B	Music Videos › Holiday
    1821	Christmas: Religious	Music Videos › Holiday
    1822	Christmas: Rock	Music Videos › Holiday
    1823	Easter	Music Videos › Holiday
    1824	Halloween	Music Videos › Holiday
    1825	Thanksgiving	Music Videos › Holiday
    2039	Christmas: Country	Music Videos › Holiday
    1610	Singer/Songwriter	Music Videos
    1889	Alternative Folk	Music Videos › Singer/Songwriter
    1890	Contemporary Folk	Music Videos › Singer/Songwriter
    1891	Contemporary Singer/Songwriter	Music Videos › Singer/Songwriter
    1892	Folk-Rock	Music Videos › Singer/Songwriter
    1893	New Acoustic	Music Videos › Singer/Songwriter
    1894	Traditional Folk	Music Videos › Singer/Songwriter
    1611	Jazz	Music Videos
    1685	Big Band	Music Videos › Jazz
    1826	Avant-Garde Jazz	Music Videos › Jazz
    1828	Bop	Music Videos › Jazz
    1829	Contemporary Jazz	Music Videos › Jazz
    1830	Cool Jazz	Music Videos › Jazz
    1831	Crossover Jazz	Music Videos › Jazz
    1832	Dixieland	Music Videos › Jazz
    1833	Fusion	Music Videos › Jazz
    1834	Hard Bop	Music Videos › Jazz
    1835	Latin Jazz	Music Videos › Jazz
    1836	Mainstream Jazz	Music Videos › Jazz
    1837	Ragtime	Music Videos › Jazz
    1838	Smooth Jazz	Music Videos › Jazz
    1839	Trad Jazz	Music Videos › Jazz
    1902	Vocal Jazz	Music Videos › Jazz
    50000161	Ethio Jazz	Music Videos › Jazz
    1612	Latin	Music Videos
    1840	Alternative & Rock in Spanish	Music Videos › Latin
    1841	Baladas y Boleros	Music Videos › Latin
    1842	Contemporary Latin	Music Videos › Latin
    1843	Latin Jazz	Music Videos › Latin
    1844	Latin Urban	Music Videos › Latin
    1845	Pop in Spanish	Music Videos › Latin
    1846	Raices	Music Videos › Latin
    1847	Música Mexicana	Music Videos › Latin
    1848	Salsa y Tropical	Music Videos › Latin
    1613	New Age	Music Videos
    1849	Healing	Music Videos › New Age
    1850	Meditation	Music Videos › New Age
    1851	Nature	Music Videos › New Age
    1852	Relaxation	Music Videos › New Age
    1853	Travel	Music Videos › New Age
    1948	Yoga	Music Videos › New Age
    1614	Pop	Music Videos
    1655	C-Pop	Music Videos › Pop
    1656	Cantopop/HK-Pop	Music Videos › Pop
    1657	Korean Folk-Pop	Music Videos › Pop
    1658	Mandopop	Music Videos › Pop
    1659	Tai-Pop	Music Videos › Pop
    1660	Malaysian Pop	Music Videos › Pop
    1661	Pinoy Pop	Music Videos › Pop
    1662	Original Pilipino Music	Music Videos › Pop
    1663	Manilla Sound	Music Videos › Pop
    1664	Indo Pop	Music Videos › Pop
    1665	Thai Pop	Music Videos › Pop
    1686	K-Pop	Music Videos › Pop
    1723	Oldies	Music Videos › Pop
    1854	Adult Contemporary	Music Videos › Pop
    1855	Britpop	Music Videos › Pop
    1856	Pop/Rock	Music Videos › Pop
    1857	Soft Rock	Music Videos › Pop
    1858	Teen Pop	Music Videos › Pop
    1949	Tribute	Music Videos › Pop
    1950	Shows	Music Videos › Pop
    1996	Turkish Pop	Music Videos › Pop
    2003	Pop in Russian	Music Videos › Pop
    2015	Levant Pop	Music Videos › Pop
    2016	Iraqi Pop	Music Videos › Pop
    2017	Egyptian Pop	Music Videos › Pop
    2018	Maghreb Pop	Music Videos › Pop
    2019	Khaleeji Pop	Music Videos › Pop
    50000134	Deutschpop	Music Videos › Pop
    50000164	T-Pop	Music Videos › Pop
    1615	R&B/Soul	Music Videos
    1859	Contemporary R&B	Music Videos › R&B/Soul
    1860	Disco	Music Videos › R&B/Soul
    1861	Doo Wop	Music Videos › R&B/Soul
    1862	Funk	Music Videos › R&B/Soul
    1863	Motown	Music Videos › R&B/Soul
    1864	Neo-Soul	Music Videos › R&B/Soul
    1865	Soul	Music Videos › R&B/Soul
    1616	Soundtrack	Music Videos
    1718	Sound Effects	Music Videos › Soundtrack
    1895	Foreign Cinema	Music Videos › Soundtrack
    1896	Musicals	Music Videos › Soundtrack
    1897	Original Score	Music Videos › Soundtrack
    1898	Soundtrack	Music Videos › Soundtrack
    1899	TV Soundtrack	Music Videos › Soundtrack
    1959	Video Game	Music Videos › Soundtrack
    1617	Dance	Music Videos
    1786	Breakbeat	Music Videos › Dance
    1787	Exercise	Music Videos › Dance
    1788	Garage	Music Videos › Dance
    1789	Hardcore	Music Videos › Dance
    1790	House	Music Videos › Dance
    1791	Jungle/Drum'n'bass	Music Videos › Dance
    1792	Techno	Music Videos › Dance
    1793	Trance	Music Videos › Dance
    2032	Maghreb Dance	Music Videos › Dance
    1618	Hip-Hop/Rap	Music Videos
    1646	Chinese Hip-Hop	Music Videos › Hip-Hop/Rap
    1647	Korean Hip-Hop	Music Videos › Hip-Hop/Rap
    1801	Alternative Rap	Music Videos › Hip-Hop/Rap
    1802	Dirty South	Music Videos › Hip-Hop/Rap
    1803	East Coast Rap	Music Videos › Hip-Hop/Rap
    1804	Gangsta Rap	Music Videos › Hip-Hop/Rap
    1805	Hardcore Rap	Music Videos › Hip-Hop/Rap
    1806	Hip-Hop	Music Videos › Hip-Hop/Rap
    1807	Latin Rap	Music Videos › Hip-Hop/Rap
    1808	Old School Rap	Music Videos › Hip-Hop/Rap
    1809	Rap	Music Videos › Hip-Hop/Rap
    1810	Underground Rap	Music Videos › Hip-Hop/Rap
    1811	West Coast Rap	Music Videos › Hip-Hop/Rap
    1943	UK Hip-Hop	Music Videos › Hip-Hop/Rap
    1999	Turkish Hip-Hop/Rap	Music Videos › Hip-Hop/Rap
    2005	Hip-Hop in Russian	Music Videos › Hip-Hop/Rap
    2020	Levant Hip-Hop	Music Videos › Hip-Hop/Rap
    2021	Egyptian Hip-Hop	Music Videos › Hip-Hop/Rap
    2022	Maghreb Hip-Hop	Music Videos › Hip-Hop/Rap
    2023	Khaleeji Hip-Hop	Music Videos › Hip-Hop/Rap
    50000137	Deutschrap	Music Videos › Hip-Hop/Rap
    50000155	Ghanaian Drill	Music Videos › Hip-Hop/Rap
    50000158	South African Hip-Hop	Music Videos › Hip-Hop/Rap
    1619	World	Music Videos
    1699	Dini	Music Videos › World
    1702	Dangdut	Music Videos › World
    1703	Indonesian Religious	Music Videos › World
    1705	Calypso	Music Videos › World
    1706	Soca	Music Videos › World
    1711	Farsi	Music Videos › World
    1712	Israeli	Music Videos › World
    1725	Flamenco	Music Videos › World
    1726	Tango	Music Videos › World
    1727	Fado	Music Videos › World
    1728	Iberia	Music Videos › World
    1907	Asia	Music Videos › World
    1908	Australia	Music Videos › World
    1909	Cajun	Music Videos › World
    1910	Caribbean	Music Videos › World
    1911	Celtic	Music Videos › World
    1912	Celtic Folk	Music Videos › World
    1913	Contemporary Celtic	Music Videos › World
    1914	Europe	Music Videos › World
    1915	France	Music Videos › World
    1916	Hawaii	Music Videos › World
    1917	Japan	Music Videos › World
    1918	Klezmer	Music Videos › World
    1919	North America	Music Videos › World
    1920	Polka	Music Videos › World
    1921	South Africa	Music Videos › World
    1922	South America	Music Videos › World
    1923	Traditional Celtic	Music Videos › World
    1924	Worldbeat	Music Videos › World
    1925	Zydeco	Music Videos › World
    1620	Alternative	Music Videos
    1635	Chinese Alt	Music Videos › Alternative
    1636	Korean Indie	Music Videos › Alternative
    1731	College Rock	Music Videos › Alternative
    1732	Goth Rock	Music Videos › Alternative
    1733	Grunge	Music Videos › Alternative
    1734	Indie Rock	Music Videos › Alternative
    1735	New Wave	Music Videos › Alternative
    1736	Punk	Music Videos › Alternative
    1945	EMO	Music Videos › Alternative
    1946	Pop Punk	Music Videos › Alternative
    1947	Indie Pop	Music Videos › Alternative
    1998	Turkish Alternative	Music Videos › Alternative
    2024	Indie Levant	Music Videos › Alternative
    2025	Indie Egyptian	Music Videos › Alternative
    2026	Indie Maghreb	Music Videos › Alternative
    1621	Rock	Music Videos
    1653	Chinese Rock	Music Videos › Rock
    1654	Korean Rock	Music Videos › Rock
    1688	Heavy Metal	Music Videos › Rock
    1870	Adult Alternative	Music Videos › Rock
    1871	American Trad Rock	Music Videos › Rock
    1872	Arena Rock	Music Videos › Rock
    1873	Blues-Rock	Music Videos › Rock
    1874	British Invasion	Music Videos › Rock
    1875	Death Metal/Black Metal	Music Videos › Rock
    1876	Glam Rock	Music Videos › Rock
    1877	Hair Metal	Music Videos › Rock
    1878	Hard Rock	Music Videos › Rock
    1879	Jam Bands	Music Videos › Rock
    1880	Prog-Rock/Art Rock	Music Videos › Rock
    1881	Psychedelic	Music Videos › Rock
    1882	Rock & Roll	Music Videos › Rock
    1883	Rockabilly	Music Videos › Rock
    1884	Roots Rock	Music Videos › Rock
    1885	Singer/Songwriter	Music Videos › Rock
    1886	Southern Rock	Music Videos › Rock
    1887	Surf	Music Videos › Rock
    1888	Tex-Mex	Music Videos › Rock
    1997	Turkish Rock	Music Videos › Rock
    2004	Rock in Russian	Music Videos › Rock
    1622	Christian	Music Videos
    1747	CCM	Music Videos › Christian
    1748	Christian Metal	Music Videos › Christian
    1749	Christian Pop	Music Videos › Christian
    1750	Christian Rap	Music Videos › Christian
    1751	Christian Rock	Music Videos › Christian
    1752	Classic Christian	Music Videos › Christian
    1753	Contemporary Gospel	Music Videos › Christian
    1754	Gospel	Music Videos › Christian
    1755	Praise & Worship	Music Videos › Christian
    1756	Southern Gospel	Music Videos › Christian
    1757	Traditional Gospel	Music Videos › Christian
    1623	Vocal	Music Videos
    1666	Trot	Music Videos › Vocal
    1900	Standards	Music Videos › Vocal
    1901	Traditional Pop	Music Videos › Vocal
    1903	Vocal Pop	Music Videos › Vocal
    1624	Reggae	Music Videos
    1866	Modern Dancehall	Music Videos › Reggae
    1867	Dub	Music Videos › Reggae
    1868	Roots Reggae	Music Videos › Reggae
    1869	Ska	Music Videos › Reggae
    1944	Lovers Rock	Music Videos › Reggae
    1625	Easy Listening	Music Videos
    1794	Lounge	Music Videos › Easy Listening
    1795	Swing	Music Videos › Easy Listening
    1626	Podcasts	Music Videos
    1627	J-Pop	Music Videos
    1628	Enka	Music Videos
    1629	Anime	Music Videos
    1630	Kayokyoku	Music Videos
    1631	Disney	Music Videos
    1632	French Pop	Music Videos
    1633	German Pop	Music Videos
    1634	German Folk	Music Videos
    1637	Chinese	Music Videos
    1638	Chinese Classical	Music Videos › Chinese
    1639	Chinese Flute	Music Videos › Chinese
    1640	Chinese Opera	Music Videos › Chinese
    1641	Chinese Orchestral	Music Videos › Chinese
    1642	Chinese Regional Folk	Music Videos › Chinese
    1643	Chinese Strings	Music Videos › Chinese
    1644	Taiwanese Folk	Music Videos › Chinese
    1645	Tibetan Native Music	Music Videos › Chinese
    1648	Korean	Music Videos
    1649	Korean Classical	Music Videos › Korean
    1650	Korean Trad Song	Music Videos › Korean
    1651	Korean Trad Instrumental	Music Videos › Korean
    1652	Korean Trad Theater	Music Videos › Korean
    1671	Brazilian	Music Videos
    1672	Axé	Music Videos › Brazilian
    1673	Baile Funk	Music Videos › Brazilian
    1674	Bossa Nova	Music Videos › Brazilian
    1675	Choro	Music Videos › Brazilian
    1676	Forro	Music Videos › Brazilian
    1677	Frevo	Music Videos › Brazilian
    1678	MPB	Music Videos › Brazilian
    1679	Pagode	Music Videos › Brazilian
    1680	Samba	Music Videos › Brazilian
    1681	Sertanejo	Music Videos › Brazilian
    1683	Fitness & Workout	Music Videos
    1684	Instrumental	Music Videos
    1687	Karaoke	Music Videos
    1689	Spoken Word	Music Videos
    1690	Indian	Music Videos
    1691	Bollywood	Music Videos › Indian
    1694	Regional Indian	Music Videos › Indian
    1692	Tamil	Music Videos › Indian › Regional Indian
    1693	Telugu	Music Videos › Indian › Regional Indian
    1962	Malayalam	Music Videos › Indian › Regional Indian
    1963	Kannada	Music Videos › Indian › Regional Indian
    1964	Marathi	Music Videos › Indian › Regional Indian
    1965	Gujarati	Music Videos › Indian › Regional Indian
    1966	Assamese	Music Videos › Indian › Regional Indian
    1967	Bhojpuri	Music Videos › Indian › Regional Indian
    1968	Haryanvi	Music Videos › Indian › Regional Indian
    1969	Odia	Music Videos › Indian › Regional Indian
    1970	Rajasthani	Music Videos › Indian › Regional Indian
    1971	Urdu	Music Videos › Indian › Regional Indian
    1972	Punjabi	Music Videos › Indian › Regional Indian
    1960	Punjabi Pop	Music Videos › Indian › Regional Indian › Punjabi
    1973	Bengali	Music Videos › Indian › Regional Indian
    1961	Rabindra Sangeet	Music Videos › Indian › Regional Indian › Bengali
    1695	Devotional & Spiritual	Music Videos › Indian
    1696	Sufi	Music Videos › Indian
    1697	Indian Classical	Music Videos › Indian
    1974	Carnatic Classical	Music Videos › Indian › Indian Classical
    1975	Hindustani Classical	Music Videos › Indian › Indian Classical
    1704	Indian Pop	Music Videos › Indian
    1707	Ghazals	Music Videos › Indian
    1708	Indian Folk	Music Videos › Indian
    1713	Arabic	Music Videos
    1714	Khaleeji	Music Videos › Arabic
    2009	Khaleeji Jalsat	Music Videos › Arabic › Khaleeji
    2010	Khaleeji Shailat	Music Videos › Arabic › Khaleeji
    1715	North African	Music Videos › Arabic
    1716	Arabic Pop	Music Videos › Arabic
    1717	Islamic	Music Videos › Arabic
    2006	Levant	Music Videos › Arabic
    2007	Dabke	Music Videos › Arabic › Levant
    2008	Maghreb Rai	Music Videos › Arabic
    1719	Folk	Music Videos
    2030	Iraqi Folk	Music Videos › Folk
    2031	Khaleeji Folk	Music Videos › Folk
    1720	Orchestral	Music Videos
    1721	Marching	Music Videos
    1729	Russian	Music Videos
    1698	Chanson in Russian	Music Videos › Russian
    2001	Romance in Russian	Music Videos › Russian
    2002	Bard in Russian	Music Videos › Russian
    1730	Turkish	Music Videos
    1700	Halk	Music Videos › Turkish
    1701	Sanat	Music Videos › Turkish
    1709	Arabesque	Music Videos › Turkish
    1993	Özgün	Music Videos › Turkish
    1994	Fantezi	Music Videos › Turkish
    1995	Religious	Music Videos › Turkish
    1904	African	Music Videos
    1710	Afrikaans	Music Videos › African
    1905	Afro-Beat	Music Videos › African
    1906	Afro-Pop	Music Videos › African
    1976	Afro House	Music Videos › African
    1977	Afro Soul	Music Videos › African
    1978	Afrobeats	Music Videos › African
    1979	Benga	Music Videos › African
    1980	Bongo-Flava	Music Videos › African
    1981	Coupé-Décalé	Music Videos › African
    1982	Gqom	Music Videos › African
    1983	Highlife	Music Videos › African
    1984	Kuduro	Music Videos › African
    1985	Kizomba	Music Videos › African
    1986	Kwaito	Music Videos › African
    1987	Mbalax	Music Videos › African
    1988	Ndombolo	Music Videos › African
    1989	Shangaan Electro	Music Videos › African
    1990	Soukous	Music Videos › African
    1991	Taarab	Music Videos › African
    1992	Zouglou	Music Videos › African
    2000	Maskandi	Music Videos › African
    2033	Alte	Music Videos › African
    2034	Amapiano	Music Videos › African
    2035	Afro-folk	Music Videos › African
    2036	Afro-fusion	Music Videos › African
    2037	African Dancehall	Music Videos › African
    2038	African Reggae	Music Videos › African
    50000140	Genge	Music Videos › African
    50000143	Chimurenga	Music Videos › African
    50000146	Fuji	Music Videos › African
    50000149	Kwassa	Music Videos › African
    50000152	Mapouka	Music Videos › African
    1926	Inspirational	Music Videos
    1951	Cuban	Music Videos
    1952	Mambo	Music Videos › Cuban
    1953	Chachacha	Music Videos › Cuban
    1954	Guajira	Music Videos › Cuban
    1955	Son	Music Videos › Cuban
    1956	Bolero	Music Videos › Cuban
    1957	Guaracha	Music Videos › Cuban
    1958	Timba	Music Videos › Cuban
    2011	Tarab	Music Videos
    2012	Iraqi Tarab	Music Videos › Tarab
    2013	Egyptian Tarab	Music Videos › Tarab
    2014	Khaleeji Tarab	Music Videos › Tarab
    2040	Hörspiele	Music Videos
    50000122	Jewish Music	Music Videos
    50000125	Jewish Holidays	Music Videos › Jewish Music
    50000128	Klezmer	Music Videos › Jewish Music
    """#

    // Podcasts (mediaID: 26, 111 entries)
    private static let podcastsTable = #"""
    26	Podcasts
    1301	Arts	Podcasts
    1306	Food	Podcasts › Arts
    1402	Design	Podcasts › Arts
    1405	Performing Arts	Podcasts › Arts
    1406	Visual Arts	Podcasts › Arts
    1459	Fashion & Beauty	Podcasts › Arts
    1482	Books	Podcasts › Arts
    1303	Comedy	Podcasts
    1495	Improv	Podcasts › Comedy
    1496	Comedy Interviews	Podcasts › Comedy
    1497	Stand-Up	Podcasts › Comedy
    1304	Education	Podcasts
    1498	Language Learning	Podcasts › Education
    1499	How To	Podcasts › Education
    1500	Self-Improvement	Podcasts › Education
    1501	Courses	Podcasts › Education
    1305	Kids & Family	Podcasts
    1519	Education for Kids	Podcasts › Kids & Family
    1520	Stories for Kids	Podcasts › Kids & Family
    1521	Parenting	Podcasts › Kids & Family
    1522	Pets & Animals	Podcasts › Kids & Family
    1309	TV & Film	Podcasts
    1561	TV Reviews	Podcasts › TV & Film
    1562	After Shows	Podcasts › TV & Film
    1563	Film Reviews	Podcasts › TV & Film
    1564	Film History	Podcasts › TV & Film
    1565	Film Interviews	Podcasts › TV & Film
    1310	Music	Podcasts
    1523	Music Commentary	Podcasts › Music
    1524	Music History	Podcasts › Music
    1525	Music Interviews	Podcasts › Music
    1314	Religion & Spirituality	Podcasts
    1438	Buddhism	Podcasts › Religion & Spirituality
    1439	Christianity	Podcasts › Religion & Spirituality
    1440	Islam	Podcasts › Religion & Spirituality
    1441	Judaism	Podcasts › Religion & Spirituality
    1444	Spirituality	Podcasts › Religion & Spirituality
    1463	Hinduism	Podcasts › Religion & Spirituality
    1532	Religion	Podcasts › Religion & Spirituality
    1318	Technology	Podcasts
    1321	Business	Podcasts
    1410	Careers	Podcasts › Business
    1412	Investing	Podcasts › Business
    1491	Management	Podcasts › Business
    1492	Marketing	Podcasts › Business
    1493	Entrepreneurship	Podcasts › Business
    1494	Non-Profit	Podcasts › Business
    1324	Society & Culture	Podcasts
    1302	Personal Journals	Podcasts › Society & Culture
    1320	Places & Travel	Podcasts › Society & Culture
    1443	Philosophy	Podcasts › Society & Culture
    1543	Documentary	Podcasts › Society & Culture
    1544	Relationships	Podcasts › Society & Culture
    1483	Fiction	Podcasts
    1484	Drama	Podcasts › Fiction
    1485	Science Fiction	Podcasts › Fiction
    1486	Comedy Fiction	Podcasts › Fiction
    1487	History	Podcasts
    1488	True Crime	Podcasts
    1489	News	Podcasts
    1490	Business News	Podcasts › News
    1526	Daily News	Podcasts › News
    1527	Politics	Podcasts › News
    1528	Tech News	Podcasts › News
    1529	Sports News	Podcasts › News
    1530	News Commentary	Podcasts › News
    1531	Entertainment News	Podcasts › News
    1502	Leisure	Podcasts
    1503	Automotive	Podcasts › Leisure
    1504	Aviation	Podcasts › Leisure
    1505	Hobbies	Podcasts › Leisure
    1506	Crafts	Podcasts › Leisure
    1507	Games	Podcasts › Leisure
    1508	Home & Garden	Podcasts › Leisure
    1509	Video Games	Podcasts › Leisure
    1510	Animation & Manga	Podcasts › Leisure
    1511	Government	Podcasts
    1512	Health & Fitness	Podcasts
    1513	Alternative Health	Podcasts › Health & Fitness
    1514	Fitness	Podcasts › Health & Fitness
    1515	Nutrition	Podcasts › Health & Fitness
    1516	Sexuality	Podcasts › Health & Fitness
    1517	Mental Health	Podcasts › Health & Fitness
    1518	Medicine	Podcasts › Health & Fitness
    1533	Science	Podcasts
    1534	Natural Sciences	Podcasts › Science
    1535	Social Sciences	Podcasts › Science
    1536	Mathematics	Podcasts › Science
    1537	Nature	Podcasts › Science
    1538	Astronomy	Podcasts › Science
    1539	Chemistry	Podcasts › Science
    1540	Earth Sciences	Podcasts › Science
    1541	Life Sciences	Podcasts › Science
    1542	Physics	Podcasts › Science
    1545	Sports	Podcasts
    1546	Soccer	Podcasts › Sports
    1547	Football	Podcasts › Sports
    1548	Basketball	Podcasts › Sports
    1549	Baseball	Podcasts › Sports
    1550	Hockey	Podcasts › Sports
    1551	Running	Podcasts › Sports
    1552	Rugby	Podcasts › Sports
    1553	Golf	Podcasts › Sports
    1554	Cricket	Podcasts › Sports
    1555	Wrestling	Podcasts › Sports
    1556	Tennis	Podcasts › Sports
    1557	Volleyball	Podcasts › Sports
    1558	Swimming	Podcasts › Sports
    1559	Wilderness	Podcasts › Sports
    1560	Fantasy Sports	Podcasts › Sports
    """#

    // Textbooks (mediaID: 40, 314 entries)
    private static let textbooksTable = #"""
    40	Textbooks
    15000	Arts & Entertainment	Textbooks
    15001	Art & Architecture	Textbooks › Arts & Entertainment
    15002	Urban Planning	Textbooks › Arts & Entertainment › Art & Architecture
    15003	Art History	Textbooks › Arts & Entertainment
    15004	Dance	Textbooks › Arts & Entertainment
    15005	Design	Textbooks › Arts & Entertainment
    15006	Fashion	Textbooks › Arts & Entertainment
    15007	Film	Textbooks › Arts & Entertainment
    15008	Games	Textbooks › Arts & Entertainment
    15009	Interior Design	Textbooks › Arts & Entertainment
    15010	Media Arts	Textbooks › Arts & Entertainment
    15011	Music	Textbooks › Arts & Entertainment
    15012	Performing Arts	Textbooks › Arts & Entertainment
    15013	Photography	Textbooks › Arts & Entertainment
    15014	Theater	Textbooks › Arts & Entertainment
    15015	TV	Textbooks › Arts & Entertainment
    15016	Visual Arts	Textbooks › Arts & Entertainment
    15017	Biographies & Memoirs	Textbooks
    15018	Business & Personal Finance	Textbooks
    15019	Accounting	Textbooks › Business & Personal Finance
    15020	Careers	Textbooks › Business & Personal Finance
    15021	Economics	Textbooks › Business & Personal Finance
    15022	Finance	Textbooks › Business & Personal Finance
    15023	Hospitality	Textbooks › Business & Personal Finance
    15024	Industries & Professions	Textbooks › Business & Personal Finance
    15025	Investing	Textbooks › Business & Personal Finance
    15026	Management & Leadership	Textbooks › Business & Personal Finance
    15027	Marketing & Sales	Textbooks › Business & Personal Finance
    15028	Personal Finance	Textbooks › Business & Personal Finance
    15029	Real Estate	Textbooks › Business & Personal Finance
    15030	Reference	Textbooks › Business & Personal Finance
    15031	Small Business & Entrepreneurship	Textbooks › Business & Personal Finance
    15032	Children & Teens	Textbooks
    15033	Fiction	Textbooks › Children & Teens
    15034	Nonfiction	Textbooks › Children & Teens
    15035	Comics & Graphic Novels	Textbooks
    15036	Graphic Novels	Textbooks › Comics & Graphic Novels
    15037	Manga	Textbooks › Comics & Graphic Novels
    15311	Comics	Textbooks › Comics & Graphic Novels
    15038	Communications & Media	Textbooks
    15039	Broadcasting	Textbooks › Communications & Media
    15040	Digital Media	Textbooks › Communications & Media
    15041	Journalism	Textbooks › Communications & Media
    15042	Photojournalism	Textbooks › Communications & Media
    15043	Print	Textbooks › Communications & Media
    15044	Speech	Textbooks › Communications & Media
    15045	Writing	Textbooks › Communications & Media
    15046	Computers & Internet	Textbooks
    15047	Computers	Textbooks › Computers & Internet
    15048	Databases	Textbooks › Computers & Internet
    15049	Digital Media	Textbooks › Computers & Internet
    15050	Internet	Textbooks › Computers & Internet
    15051	Network	Textbooks › Computers & Internet
    15052	Operating Systems	Textbooks › Computers & Internet
    15053	Programming	Textbooks › Computers & Internet
    15054	Software	Textbooks › Computers & Internet
    15055	System Administration	Textbooks › Computers & Internet
    15056	Cookbooks, Food & Wine	Textbooks
    15057	Beverages	Textbooks › Cookbooks, Food & Wine
    15058	Courses & Dishes	Textbooks › Cookbooks, Food & Wine
    15059	Culinary Arts	Textbooks › Cookbooks, Food & Wine
    15060	Methods	Textbooks › Cookbooks, Food & Wine
    15061	Reference	Textbooks › Cookbooks, Food & Wine
    15062	Regional & Ethnic	Textbooks › Cookbooks, Food & Wine
    15063	Special Diet	Textbooks › Cookbooks, Food & Wine
    15064	Special Occasions	Textbooks › Cookbooks, Food & Wine
    15065	Specific Ingredients	Textbooks › Cookbooks, Food & Wine
    15066	Engineering	Textbooks
    15067	Aeronautics	Textbooks › Engineering
    15068	Chemical & Petroleum Engineering	Textbooks › Engineering
    15069	Civil Engineering	Textbooks › Engineering
    15070	Computer Science	Textbooks › Engineering
    15071	Electrical Engineering	Textbooks › Engineering
    15072	Environmental Engineering	Textbooks › Engineering
    15073	Mechanical Engineering	Textbooks › Engineering
    15074	Power Resources	Textbooks › Engineering
    15075	Fiction & Literature	Textbooks
    15076	Latino	Textbooks › Fiction & Literature
    15077	Action & Adventure	Textbooks › Fiction & Literature
    15078	African American	Textbooks › Fiction & Literature
    15079	Anthologies	Textbooks › Fiction & Literature
    15080	Classics	Textbooks › Fiction & Literature
    15081	Comparative Literature	Textbooks › Fiction & Literature
    15082	Erotica	Textbooks › Fiction & Literature
    15083	Gay	Textbooks › Fiction & Literature
    15084	Ghost	Textbooks › Fiction & Literature
    15085	Historical	Textbooks › Fiction & Literature
    15086	Horror	Textbooks › Fiction & Literature
    15087	Literary	Textbooks › Fiction & Literature
    15088	Literary Criticism	Textbooks › Fiction & Literature
    15089	Poetry	Textbooks › Fiction & Literature
    15090	Religious	Textbooks › Fiction & Literature
    15091	Short Stories	Textbooks › Fiction & Literature
    15092	Health, Mind & Body	Textbooks
    15093	Fitness	Textbooks › Health, Mind & Body
    15094	Self-Improvement	Textbooks › Health, Mind & Body
    15095	History	Textbooks
    15096	Africa	Textbooks › History
    15097	Americas	Textbooks › History
    15098	Canada	Textbooks › History › Americas
    15099	Latin America	Textbooks › History › Americas
    15100	United States	Textbooks › History › Americas
    15101	Ancient	Textbooks › History
    15102	Asia	Textbooks › History
    15103	Australia & Oceania	Textbooks › History
    15104	Europe	Textbooks › History
    15105	Middle East	Textbooks › History
    15106	Military	Textbooks › History
    15107	World	Textbooks › History
    15108	Humor	Textbooks
    15109	Language Studies	Textbooks
    15110	African Languages	Textbooks › Language Studies
    15111	Ancient Languages	Textbooks › Language Studies
    15112	Arabic	Textbooks › Language Studies
    15113	Bilingual Editions	Textbooks › Language Studies
    15114	Chinese	Textbooks › Language Studies
    15115	English	Textbooks › Language Studies
    15116	French	Textbooks › Language Studies
    15117	German	Textbooks › Language Studies
    15118	Hebrew	Textbooks › Language Studies
    15119	Hindi	Textbooks › Language Studies
    15120	Indigenous Languages	Textbooks › Language Studies
    15121	Italian	Textbooks › Language Studies
    15122	Japanese	Textbooks › Language Studies
    15123	Korean	Textbooks › Language Studies
    15124	Linguistics	Textbooks › Language Studies
    15125	Other Language	Textbooks › Language Studies
    15126	Portuguese	Textbooks › Language Studies
    15127	Russian	Textbooks › Language Studies
    15128	Spanish	Textbooks › Language Studies
    15129	Speech Pathology	Textbooks › Language Studies
    15130	Lifestyle & Home	Textbooks
    15131	Antiques & Collectibles	Textbooks › Lifestyle & Home
    15132	Crafts & Hobbies	Textbooks › Lifestyle & Home
    15133	Gardening	Textbooks › Lifestyle & Home
    15134	Pets	Textbooks › Lifestyle & Home
    15135	Mathematics	Textbooks
    15136	Advanced Mathematics	Textbooks › Mathematics
    15137	Algebra	Textbooks › Mathematics
    15138	Arithmetic	Textbooks › Mathematics
    15139	Calculus	Textbooks › Mathematics
    15140	Geometry	Textbooks › Mathematics
    15141	Statistics	Textbooks › Mathematics
    15142	Medicine	Textbooks
    15143	Anatomy & Physiology	Textbooks › Medicine
    15144	Dentistry	Textbooks › Medicine
    15145	Emergency Medicine	Textbooks › Medicine
    15146	Genetics	Textbooks › Medicine
    15147	Immunology	Textbooks › Medicine
    15148	Neuroscience	Textbooks › Medicine
    15149	Nursing	Textbooks › Medicine
    15150	Pharmacology & Toxicology	Textbooks › Medicine
    15151	Psychiatry	Textbooks › Medicine
    15152	Psychology	Textbooks › Medicine
    15153	Radiology	Textbooks › Medicine
    15154	Veterinary	Textbooks › Medicine
    15155	Mysteries & Thrillers	Textbooks
    15156	British Detectives	Textbooks › Mysteries & Thrillers
    15157	Hard-Boiled	Textbooks › Mysteries & Thrillers
    15158	Historical	Textbooks › Mysteries & Thrillers
    15159	Police Procedural	Textbooks › Mysteries & Thrillers
    15160	Short Stories	Textbooks › Mysteries & Thrillers
    15161	Women Sleuths	Textbooks › Mysteries & Thrillers
    15162	Nonfiction	Textbooks
    15163	Family & Relationships	Textbooks › Nonfiction
    15164	Transportation	Textbooks › Nonfiction
    15165	True Crime	Textbooks › Nonfiction
    15166	Parenting	Textbooks
    15167	Philosophy	Textbooks
    15168	Aesthetics	Textbooks › Philosophy
    15169	Epistemology	Textbooks › Philosophy
    15170	Ethics	Textbooks › Philosophy
    15171	Philosophy of Language	Textbooks › Philosophy
    15172	Logic	Textbooks › Philosophy
    15173	Metaphysics	Textbooks › Philosophy
    15174	Political Philosophy	Textbooks › Philosophy
    15175	Philosophy of Religion	Textbooks › Philosophy
    15176	Politics & Current Events	Textbooks
    15177	Current Events	Textbooks › Politics & Current Events
    15178	Foreign Policy & International Relations	Textbooks › Politics & Current Events
    15179	Local Governments	Textbooks › Politics & Current Events
    15180	National Governments	Textbooks › Politics & Current Events
    15181	Political Science	Textbooks › Politics & Current Events
    15182	Public Administration	Textbooks › Politics & Current Events
    15183	World Affairs	Textbooks › Politics & Current Events
    15184	Professional & Technical	Textbooks
    15185	Design	Textbooks › Professional & Technical
    15186	Language Arts & Disciplines	Textbooks › Professional & Technical
    15187	Engineering	Textbooks › Professional & Technical
    15188	Law	Textbooks › Professional & Technical
    15189	Medical	Textbooks › Professional & Technical
    15190	Reference	Textbooks
    15191	Almanacs & Yearbooks	Textbooks › Reference
    15192	Atlases & Maps	Textbooks › Reference
    15193	Catalogs & Directories	Textbooks › Reference
    15194	Consumer Guides	Textbooks › Reference
    15195	Dictionaries & Thesauruses	Textbooks › Reference
    15196	Encyclopedias	Textbooks › Reference
    15197	Etiquette	Textbooks › Reference
    15198	Quotations	Textbooks › Reference
    15199	Study Aids	Textbooks › Reference
    15200	Words & Language	Textbooks › Reference
    15201	Writing	Textbooks › Reference
    15312	Manuals	Textbooks › Reference
    15202	Religion & Spirituality	Textbooks
    15203	Bible Studies	Textbooks › Religion & Spirituality
    15204	Bibles	Textbooks › Religion & Spirituality
    15205	Buddhism	Textbooks › Religion & Spirituality
    15206	Christianity	Textbooks › Religion & Spirituality
    15207	Comparative Religion	Textbooks › Religion & Spirituality
    15208	Hinduism	Textbooks › Religion & Spirituality
    15209	Islam	Textbooks › Religion & Spirituality
    15210	Judaism	Textbooks › Religion & Spirituality
    15211	Spirituality	Textbooks › Religion & Spirituality
    15212	Romance	Textbooks
    15213	Contemporary	Textbooks › Romance
    15214	Erotic Romance	Textbooks › Romance
    15215	MZGenre.Textbooks.Romance.Paranormal	Textbooks › Romance
    15216	Historical	Textbooks › Romance
    15217	Short Stories	Textbooks › Romance
    15218	Suspense	Textbooks › Romance
    15219	Western	Textbooks › Romance
    15220	Sci-Fi & Fantasy	Textbooks
    15221	Fantasy	Textbooks › Sci-Fi & Fantasy
    15222	Contemporary	Textbooks › Sci-Fi & Fantasy › Fantasy
    15223	Epic	Textbooks › Sci-Fi & Fantasy › Fantasy
    15224	Historical	Textbooks › Sci-Fi & Fantasy › Fantasy
    15225	Paranormal	Textbooks › Sci-Fi & Fantasy › Fantasy
    15226	Fantasy Short Stories	Textbooks › Sci-Fi & Fantasy › Fantasy
    15227	Science Fiction	Textbooks › Sci-Fi & Fantasy
    15228	Science Fiction & Literature	Textbooks › Sci-Fi & Fantasy
    15229	Adventure Sci-Fi	Textbooks › Sci-Fi & Fantasy › Science Fiction & Literature
    15230	High Tech Sci-Fi	Textbooks › Sci-Fi & Fantasy › Science Fiction & Literature
    15231	Sci-Fi Short Stories	Textbooks › Sci-Fi & Fantasy › Science Fiction & Literature
    15232	Science & Nature	Textbooks
    15233	Agriculture	Textbooks › Science & Nature
    15234	Astronomy	Textbooks › Science & Nature
    15235	Atmosphere	Textbooks › Science & Nature
    15236	Biology	Textbooks › Science & Nature
    15237	Chemistry	Textbooks › Science & Nature
    15238	Earth Sciences	Textbooks › Science & Nature
    15239	Ecology	Textbooks › Science & Nature
    15240	Environment	Textbooks › Science & Nature
    15241	Essays	Textbooks › Science & Nature
    15242	Geography	Textbooks › Science & Nature
    15243	Geology	Textbooks › Science & Nature
    15244	History	Textbooks › Science & Nature
    15245	Life Sciences	Textbooks › Science & Nature
    15246	Nature	Textbooks › Science & Nature
    15247	Physics	Textbooks › Science & Nature
    15248	Reference	Textbooks › Science & Nature
    15249	Social Science	Textbooks
    15250	Anthropology	Textbooks › Social Science
    15251	Archaeology	Textbooks › Social Science
    15252	Civics	Textbooks › Social Science
    15253	Government	Textbooks › Social Science
    15254	Social Studies	Textbooks › Social Science
    15255	Social Welfare	Textbooks › Social Science
    15256	Society	Textbooks › Social Science
    15257	African Studies	Textbooks › Social Science › Society
    15258	American Studies	Textbooks › Social Science › Society
    15259	Asia Pacific Studies	Textbooks › Social Science › Society
    15260	Cross-Cultural Studies	Textbooks › Social Science › Society
    15261	European Studies	Textbooks › Social Science › Society
    15262	Immigration & Emigration	Textbooks › Social Science › Society
    15263	Indigenous Studies	Textbooks › Social Science › Society
    15264	Latin & Caribbean Studies	Textbooks › Social Science › Society
    15265	Middle Eastern Studies	Textbooks › Social Science › Society
    15266	Race & Ethnicity Studies	Textbooks › Social Science › Society
    15267	Sexuality Studies	Textbooks › Social Science › Society
    15268	Women's Studies	Textbooks › Social Science › Society
    15269	Sociology	Textbooks › Social Science
    15270	Sports & Outdoors	Textbooks
    15271	Baseball	Textbooks › Sports & Outdoors
    15272	Basketball	Textbooks › Sports & Outdoors
    15273	Coaching	Textbooks › Sports & Outdoors
    15274	Equestrian	Textbooks › Sports & Outdoors
    15275	Extreme Sports	Textbooks › Sports & Outdoors
    15276	Football	Textbooks › Sports & Outdoors
    15277	Golf	Textbooks › Sports & Outdoors
    15278	Hockey	Textbooks › Sports & Outdoors
    15279	Motor Sports	Textbooks › Sports & Outdoors
    15280	Mountaineering	Textbooks › Sports & Outdoors
    15281	Outdoors	Textbooks › Sports & Outdoors
    15282	Racket Sports	Textbooks › Sports & Outdoors
    15283	Sports Reference	Textbooks › Sports & Outdoors
    15284	Soccer	Textbooks › Sports & Outdoors
    15285	Training	Textbooks › Sports & Outdoors
    15286	Water Sports	Textbooks › Sports & Outdoors
    15287	Winter Sports	Textbooks › Sports & Outdoors
    15288	Teaching & Learning	Textbooks
    15289	Adult Education	Textbooks › Teaching & Learning
    15290	Curriculum & Teaching	Textbooks › Teaching & Learning
    15291	Educational Leadership	Textbooks › Teaching & Learning
    15292	Educational Technology	Textbooks › Teaching & Learning
    15293	Family & Childcare	Textbooks › Teaching & Learning
    15294	Information & Library Science	Textbooks › Teaching & Learning
    15295	Learning Resources	Textbooks › Teaching & Learning
    15296	Psychology & Research	Textbooks › Teaching & Learning
    15297	Special Education	Textbooks › Teaching & Learning
    15298	Travel & Adventure	Textbooks
    15299	Travel in Africa	Textbooks › Travel & Adventure
    15300	Americas	Textbooks › Travel & Adventure
    15301	Travel in Canada	Textbooks › Travel & Adventure › Americas
    15302	Travel in Latin America	Textbooks › Travel & Adventure › Americas
    15303	Travel in the United States	Textbooks › Travel & Adventure › Americas
    15304	Travel in Asia	Textbooks › Travel & Adventure
    15305	Travel in the Caribbean	Textbooks › Travel & Adventure
    15306	Travel Essays & Memoirs	Textbooks › Travel & Adventure
    15307	Travel in Europe	Textbooks › Travel & Adventure
    15308	Travel in the Middle East	Textbooks › Travel & Adventure
    15309	Oceania	Textbooks › Travel & Adventure
    15310	Specialty Travel	Textbooks › Travel & Adventure
    """#

    // Tones (mediaID: 37, 525 entries)
    private static let tonesTable = #"""
    37	Tones
    8053	Ringtones	Tones
    8001	Alternative	Tones › Ringtones
    8055	Chinese Alt	Tones › Ringtones › Alternative
    8056	College Rock	Tones › Ringtones › Alternative
    8057	Goth Rock	Tones › Ringtones › Alternative
    8058	Grunge	Tones › Ringtones › Alternative
    8059	Indie Rock	Tones › Ringtones › Alternative
    8060	Korean Indie	Tones › Ringtones › Alternative
    8061	New Wave	Tones › Ringtones › Alternative
    8062	Punk	Tones › Ringtones › Alternative
    8362	EMO	Tones › Ringtones › Alternative
    8363	Pop Punk	Tones › Ringtones › Alternative
    8364	Indie Pop	Tones › Ringtones › Alternative
    8415	Turkish Alternative	Tones › Ringtones › Alternative
    8441	Indie Levant	Tones › Ringtones › Alternative
    8442	Indie Egyptian	Tones › Ringtones › Alternative
    8443	Indie Maghreb	Tones › Ringtones › Alternative
    8002	Blues	Tones › Ringtones
    8069	Acoustic Blues	Tones › Ringtones › Blues
    8070	Chicago Blues	Tones › Ringtones › Blues
    8071	Classic Blues	Tones › Ringtones › Blues
    8072	Contemporary Blues	Tones › Ringtones › Blues
    8073	Country Blues	Tones › Ringtones › Blues
    8074	Delta Blues	Tones › Ringtones › Blues
    8075	Electric Blues	Tones › Ringtones › Blues
    8003	Children's Music	Tones › Ringtones
    8087	Lullabies	Tones › Ringtones › Children's Music
    8088	Sing-Along	Tones › Ringtones › Children's Music
    8089	Stories	Tones › Ringtones › Children's Music
    8004	Classical	Tones › Ringtones
    8021	Opera	Tones › Ringtones › Classical
    8111	Avant-Garde	Tones › Ringtones › Classical
    8112	Baroque Era	Tones › Ringtones › Classical
    8113	Chamber Music	Tones › Ringtones › Classical
    50000322	Sonata	Tones › Ringtones › Classical › Chamber Music
    50000323	String Quartet	Tones › Ringtones › Classical › Chamber Music
    8114	Chant	Tones › Ringtones › Classical
    8115	Choral	Tones › Ringtones › Classical
    8116	Classical Crossover	Tones › Ringtones › Classical
    8117	Early Music	Tones › Ringtones › Classical
    8118	High Classical	Tones › Ringtones › Classical
    8119	Impressionist	Tones › Ringtones › Classical
    8120	Medieval Era	Tones › Ringtones › Classical
    8121	Minimalism	Tones › Ringtones › Classical
    8122	Modern Era	Tones › Ringtones › Classical
    8123	Orchestral	Tones › Ringtones › Classical
    50000318	Concerto Grosso	Tones › Ringtones › Classical › Orchestral
    50000319	Concerto	Tones › Ringtones › Classical › Orchestral
    50000320	Symphony	Tones › Ringtones › Classical › Orchestral
    50000321	Tone Poem	Tones › Ringtones › Classical › Orchestral
    8124	Renaissance	Tones › Ringtones › Classical
    50000358	Meistergesang	Tones › Ringtones › Classical › Renaissance
    50000359	Prima Pratica	Tones › Ringtones › Classical › Renaissance
    8125	Romantic Era	Tones › Ringtones › Classical
    8126	Wedding Music	Tones › Ringtones › Classical
    8345	Art Song	Tones › Ringtones › Classical
    8346	Brass & Woodwinds	Tones › Ringtones › Classical
    8347	Solo Instrumental	Tones › Ringtones › Classical
    50000324	Fantasy	Tones › Ringtones › Classical › Solo Instrumental
    50000325	Nocturne	Tones › Ringtones › Classical › Solo Instrumental
    8348	Contemporary Era	Tones › Ringtones › Classical
    8349	Oratorio	Tones › Ringtones › Classical
    8350	Cantata	Tones › Ringtones › Classical
    8351	Electronic	Tones › Ringtones › Classical
    8352	Sacred	Tones › Ringtones › Classical
    8353	Guitar	Tones › Ringtones › Classical
    8354	Piano	Tones › Ringtones › Classical
    8355	Violin	Tones › Ringtones › Classical
    8356	Cello	Tones › Ringtones › Classical
    8357	Percussion	Tones › Ringtones › Classical
    50000312	Experimental Classical	Tones › Ringtones › Classical
    50000316	Electroacoustic	Tones › Ringtones › Classical › Experimental Classical
    50000317	Music Theatre	Tones › Ringtones › Classical › Experimental Classical
    50000313	Stage Works	Tones › Ringtones › Classical
    50000326	Opera	Tones › Ringtones › Classical › Stage Works
    50000327	Ballet	Tones › Ringtones › Classical › Stage Works
    50000314	Vocal Music	Tones › Ringtones › Classical
    50000328	Cantata	Tones › Ringtones › Classical › Vocal Music
    50000329	Art Song	Tones › Ringtones › Classical › Vocal Music
    50000330	Chant	Tones › Ringtones › Classical › Vocal Music
    50000331	Choral	Tones › Ringtones › Classical › Vocal Music
    50000332	Oratorio	Tones › Ringtones › Classical › Vocal Music
    50000333	Sacred	Tones › Ringtones › Classical › Vocal Music
    50000334	Passion	Tones › Ringtones › Classical › Vocal Music
    50000335	Mass	Tones › Ringtones › Classical › Vocal Music
    50000336	Lied	Tones › Ringtones › Classical › Vocal Music
    50000337	Polyphony	Tones › Ringtones › Classical › Vocal Music
    50000338	Gregorian Chant	Tones › Ringtones › Classical › Vocal Music
    50000339	Chanson	Tones › Ringtones › Classical › Vocal Music
    50000340	Air de Cours	Tones › Ringtones › Classical › Vocal Music
    50000341	English Ayre	Tones › Ringtones › Classical › Vocal Music
    50000342	Concert Aria	Tones › Ringtones › Classical › Vocal Music
    50000343	Carol	Tones › Ringtones › Classical › Vocal Music
    50000315	Film Music	Tones › Ringtones › Classical
    50000344	Video Game	Tones › Ringtones › Classical › Film Music
    50000345	Original Score	Tones › Ringtones › Classical › Film Music
    50000346	Medieval	Tones › Ringtones › Classical
    50000353	Ars Nova	Tones › Ringtones › Classical › Medieval
    50000354	Ars Antiqua	Tones › Ringtones › Classical › Medieval
    50000355	Minnesang	Tones › Ringtones › Classical › Medieval
    50000356	Troubadour Music	Tones › Ringtones › Classical › Medieval
    50000357	Trouvère Music	Tones › Ringtones › Classical › Medieval
    50000347	Baroque	Tones › Ringtones › Classical
    50000360	French Baroque	Tones › Ringtones › Classical › Baroque
    50000361	Seconda Pratica	Tones › Ringtones › Classical › Baroque
    50000348	Classical	Tones › Ringtones › Classical
    50000362	First Viennese School	Tones › Ringtones › Classical › Classical
    50000349	Romantic	Tones › Ringtones › Classical
    50000363	Early Romantic	Tones › Ringtones › Classical › Romantic
    50000364	Late Romantic	Tones › Ringtones › Classical › Romantic
    50000365	Nationalism	Tones › Ringtones › Classical › Romantic
    50000366	Bel Canto	Tones › Ringtones › Classical › Romantic
    50000350	Early 20th Century	Tones › Ringtones › Classical
    50000367	Modernism	Tones › Ringtones › Classical › Early 20th Century
    50000368	Impressionism	Tones › Ringtones › Classical › Early 20th Century
    50000369	Expressionism	Tones › Ringtones › Classical › Early 20th Century
    50000370	Neoclassicism	Tones › Ringtones › Classical › Early 20th Century
    50000371	Second Viennese School	Tones › Ringtones › Classical › Early 20th Century
    50000372	Serialism	Tones › Ringtones › Classical › Early 20th Century
    50000373	Dodecaphony	Tones › Ringtones › Classical › Early 20th Century
    50000374	Musique concrète	Tones › Ringtones › Classical › Early 20th Century
    50000351	Late 20th Century	Tones › Ringtones › Classical
    50000375	Avant-Garde	Tones › Ringtones › Classical › Late 20th Century
    50000376	Post-modernism	Tones › Ringtones › Classical › Late 20th Century
    50000377	New Simplicity	Tones › Ringtones › Classical › Late 20th Century
    50000378	New Complexity	Tones › Ringtones › Classical › Late 20th Century
    50000379	Music Theatre	Tones › Ringtones › Classical › Late 20th Century
    50000380	Spectral Music	Tones › Ringtones › Classical › Late 20th Century
    50000352	21st Century	Tones › Ringtones › Classical
    50000381	Minimalism	Tones › Ringtones › Classical › 21st Century
    50000382	PostMinimalism	Tones › Ringtones › Classical › 21st Century
    50000383	Eclecticism	Tones › Ringtones › Classical › 21st Century
    50000384	Polystylism	Tones › Ringtones › Classical › 21st Century
    8005	Comedy	Tones › Ringtones
    8127	Novelty	Tones › Ringtones › Comedy
    8128	Standup Comedy	Tones › Ringtones › Comedy
    8006	Country	Tones › Ringtones
    8129	Alternative Country	Tones › Ringtones › Country
    8130	Americana	Tones › Ringtones › Country
    8131	Bluegrass	Tones › Ringtones › Country
    8132	Contemporary Bluegrass	Tones › Ringtones › Country
    8133	Contemporary Country	Tones › Ringtones › Country
    8134	Country Gospel	Tones › Ringtones › Country
    8135	Honky Tonk	Tones › Ringtones › Country
    8136	Outlaw Country	Tones › Ringtones › Country
    8137	Thai Country	Tones › Ringtones › Country
    8138	Traditional Bluegrass	Tones › Ringtones › Country
    8139	Traditional Country	Tones › Ringtones › Country
    8140	Urban Cowboy	Tones › Ringtones › Country
    50000132	Country Hip-Hop/Rap	Tones › Ringtones › Country
    8007	Dance	Tones › Ringtones
    8141	Breakbeat	Tones › Ringtones › Dance
    8142	Exercise	Tones › Ringtones › Dance
    8143	Garage	Tones › Ringtones › Dance
    8144	Hardcore	Tones › Ringtones › Dance
    8145	House	Tones › Ringtones › Dance
    8146	Jungle/Drum'n'bass	Tones › Ringtones › Dance
    8147	Techno	Tones › Ringtones › Dance
    8148	Trance	Tones › Ringtones › Dance
    8449	Maghreb Dance	Tones › Ringtones › Dance
    8008	Electronic	Tones › Ringtones
    8153	Ambient	Tones › Ringtones › Electronic
    8154	Downtempo	Tones › Ringtones › Electronic
    8155	Electronica	Tones › Ringtones › Electronic
    8156	IDM/Experimental	Tones › Ringtones › Electronic
    8157	Industrial	Tones › Ringtones › Electronic
    8358	Dubstep	Tones › Ringtones › Electronic
    8359	Bass	Tones › Ringtones › Electronic
    8444	Levant Electronic	Tones › Ringtones › Electronic
    8445	Electro-Cha'abi	Tones › Ringtones › Electronic
    8446	Maghreb Electronic	Tones › Ringtones › Electronic
    8009	Enka	Tones › Ringtones
    8010	French Pop	Tones › Ringtones
    8011	German Folk	Tones › Ringtones
    8012	German Pop	Tones › Ringtones
    8013	Hip-Hop/Rap	Tones › Ringtones
    8160	Alternative Rap	Tones › Ringtones › Hip-Hop/Rap
    8161	Chinese Hip-Hop	Tones › Ringtones › Hip-Hop/Rap
    8162	Dirty South	Tones › Ringtones › Hip-Hop/Rap
    8163	East Coast Rap	Tones › Ringtones › Hip-Hop/Rap
    8164	Gangsta Rap	Tones › Ringtones › Hip-Hop/Rap
    8165	Hardcore Rap	Tones › Ringtones › Hip-Hop/Rap
    8166	Hip-Hop	Tones › Ringtones › Hip-Hop/Rap
    8167	Korean Hip-Hop	Tones › Ringtones › Hip-Hop/Rap
    8168	Latin Rap	Tones › Ringtones › Hip-Hop/Rap
    8169	Old School Rap	Tones › Ringtones › Hip-Hop/Rap
    8170	Rap	Tones › Ringtones › Hip-Hop/Rap
    8171	Underground Rap	Tones › Ringtones › Hip-Hop/Rap
    8172	West Coast Rap	Tones › Ringtones › Hip-Hop/Rap
    8360	UK Hip Hop	Tones › Ringtones › Hip-Hop/Rap
    8416	Turkish Hip-Hop/Rap	Tones › Ringtones › Hip-Hop/Rap
    8422	Hip-Hop in Russian	Tones › Ringtones › Hip-Hop/Rap
    8437	Levant Hip-Hop	Tones › Ringtones › Hip-Hop/Rap
    8438	Egyptian Hip-Hop	Tones › Ringtones › Hip-Hop/Rap
    8439	Maghreb Hip-Hop	Tones › Ringtones › Hip-Hop/Rap
    8440	Khaleeji Hip-Hop	Tones › Ringtones › Hip-Hop/Rap
    50000138	Deutschrap	Tones › Ringtones › Hip-Hop/Rap
    50000156	Ghanaian Drill	Tones › Ringtones › Hip-Hop/Rap
    50000159	South African Hip-Hop	Tones › Ringtones › Hip-Hop/Rap
    8014	Holiday	Tones › Ringtones
    8173	Chanukah	Tones › Ringtones › Holiday
    8174	Christmas	Tones › Ringtones › Holiday
    8175	Christmas: Children's	Tones › Ringtones › Holiday
    8176	Christmas: Classic	Tones › Ringtones › Holiday
    8177	Christmas: Classical	Tones › Ringtones › Holiday
    8178	Christmas: Jazz	Tones › Ringtones › Holiday
    8179	Christmas: Modern	Tones › Ringtones › Holiday
    8180	Christmas: Pop	Tones › Ringtones › Holiday
    8181	Christmas: R&B	Tones › Ringtones › Holiday
    8182	Christmas: Religious	Tones › Ringtones › Holiday
    8183	Christmas: Rock	Tones › Ringtones › Holiday
    8184	Easter	Tones › Ringtones › Holiday
    8185	Halloween	Tones › Ringtones › Holiday
    8186	Thanksgiving	Tones › Ringtones › Holiday
    8456	Christmas: Country	Tones › Ringtones › Holiday
    8015	Inspirational	Tones › Ringtones
    8016	J-Pop	Tones › Ringtones
    8017	Jazz	Tones › Ringtones
    8199	Avant-Garde Jazz	Tones › Ringtones › Jazz
    8201	Big Band	Tones › Ringtones › Jazz
    8202	Bop	Tones › Ringtones › Jazz
    8203	Contemporary Jazz	Tones › Ringtones › Jazz
    8204	Cool Jazz	Tones › Ringtones › Jazz
    8205	Crossover Jazz	Tones › Ringtones › Jazz
    8206	Dixieland	Tones › Ringtones › Jazz
    8207	Fusion	Tones › Ringtones › Jazz
    8208	Hard Bop	Tones › Ringtones › Jazz
    8209	Latin Jazz	Tones › Ringtones › Jazz
    8210	Mainstream Jazz	Tones › Ringtones › Jazz
    8211	Ragtime	Tones › Ringtones › Jazz
    8212	Smooth Jazz	Tones › Ringtones › Jazz
    8213	Trad Jazz	Tones › Ringtones › Jazz
    8302	Vocal Jazz	Tones › Ringtones › Jazz
    50000162	Ethio Jazz	Tones › Ringtones › Jazz
    8018	Kayokyoku	Tones › Ringtones
    8019	Latin	Tones › Ringtones
    8221	Alternative & Rock in Spanish	Tones › Ringtones › Latin
    8222	Baladas y Boleros	Tones › Ringtones › Latin
    8223	Contemporary Latin	Tones › Ringtones › Latin
    8224	Latin Jazz	Tones › Ringtones › Latin
    8225	Latin Urban	Tones › Ringtones › Latin
    8226	Pop in Spanish	Tones › Ringtones › Latin
    8227	Raices	Tones › Ringtones › Latin
    8228	Música Mexicana	Tones › Ringtones › Latin
    8229	Salsa y Tropical	Tones › Ringtones › Latin
    8020	New Age	Tones › Ringtones
    8231	Healing	Tones › Ringtones › New Age
    8232	Meditation	Tones › Ringtones › New Age
    8233	Nature	Tones › Ringtones › New Age
    8234	Relaxation	Tones › Ringtones › New Age
    8235	Travel	Tones › Ringtones › New Age
    8365	Yoga	Tones › Ringtones › New Age
    8022	Pop	Tones › Ringtones
    8214	K-Pop	Tones › Ringtones › Pop
    8237	Adult Contemporary	Tones › Ringtones › Pop
    8238	Britpop	Tones › Ringtones › Pop
    8239	C-Pop	Tones › Ringtones › Pop
    8240	Cantopop/HK-Pop	Tones › Ringtones › Pop
    8241	Indo Pop	Tones › Ringtones › Pop
    8242	Korean Folk-Pop	Tones › Ringtones › Pop
    8243	Malaysian Pop	Tones › Ringtones › Pop
    8244	Mandopop	Tones › Ringtones › Pop
    8245	Manilla Sound	Tones › Ringtones › Pop
    8246	Oldies	Tones › Ringtones › Pop
    8247	Original Pilipino Music	Tones › Ringtones › Pop
    8248	Pinoy Pop	Tones › Ringtones › Pop
    8249	Pop/Rock	Tones › Ringtones › Pop
    8250	Soft Rock	Tones › Ringtones › Pop
    8251	Tai-Pop	Tones › Ringtones › Pop
    8252	Teen Pop	Tones › Ringtones › Pop
    8253	Thai Pop	Tones › Ringtones › Pop
    8366	Tribute	Tones › Ringtones › Pop
    8367	Shows	Tones › Ringtones › Pop
    8413	Turkish Pop	Tones › Ringtones › Pop
    8420	Pop in Russian	Tones › Ringtones › Pop
    8432	Levant Pop	Tones › Ringtones › Pop
    8433	Iraqi Pop	Tones › Ringtones › Pop
    8434	Egyptian Pop	Tones › Ringtones › Pop
    8435	Maghreb Pop	Tones › Ringtones › Pop
    8436	Khaleeji Pop	Tones › Ringtones › Pop
    50000135	Deutschpop	Tones › Ringtones › Pop
    50000165	T-Pop	Tones › Ringtones › Pop
    8023	R&B/Soul	Tones › Ringtones
    8254	Contemporary R&B	Tones › Ringtones › R&B/Soul
    8255	Disco	Tones › Ringtones › R&B/Soul
    8256	Doo Wop	Tones › Ringtones › R&B/Soul
    8257	Funk	Tones › Ringtones › R&B/Soul
    8258	Motown	Tones › Ringtones › R&B/Soul
    8259	Neo-Soul	Tones › Ringtones › R&B/Soul
    8260	Soul	Tones › Ringtones › R&B/Soul
    8024	Reggae	Tones › Ringtones
    8261	Modern Dancehall	Tones › Ringtones › Reggae
    8262	Dub	Tones › Ringtones › Reggae
    8263	Roots Reggae	Tones › Ringtones › Reggae
    8264	Ska	Tones › Ringtones › Reggae
    8361	Lovers Rock	Tones › Ringtones › Reggae
    8025	Rock	Tones › Ringtones
    8265	Adult Alternative	Tones › Ringtones › Rock
    8266	American Trad Rock	Tones › Ringtones › Rock
    8267	Arena Rock	Tones › Ringtones › Rock
    8268	Blues-Rock	Tones › Ringtones › Rock
    8269	British Invasion	Tones › Ringtones › Rock
    8270	Chinese Rock	Tones › Ringtones › Rock
    8271	Death Metal/Black Metal	Tones › Ringtones › Rock
    8272	Glam Rock	Tones › Ringtones › Rock
    8273	Hair Metal	Tones › Ringtones › Rock
    8274	Hard Rock	Tones › Ringtones › Rock
    8275	Metal	Tones › Ringtones › Rock
    8276	Jam Bands	Tones › Ringtones › Rock
    8277	Korean Rock	Tones › Ringtones › Rock
    8278	Prog-Rock/Art Rock	Tones › Ringtones › Rock
    8279	Psychedelic	Tones › Ringtones › Rock
    8280	Rock & Roll	Tones › Ringtones › Rock
    8281	Rockabilly	Tones › Ringtones › Rock
    8282	Roots Rock	Tones › Ringtones › Rock
    8283	Singer/Songwriter	Tones › Ringtones › Rock
    8284	Southern Rock	Tones › Ringtones › Rock
    8285	Surf	Tones › Ringtones › Rock
    8286	Tex-Mex	Tones › Ringtones › Rock
    8414	Turkish Rock	Tones › Ringtones › Rock
    8421	Rock in Russian	Tones › Ringtones › Rock
    8026	Singer/Songwriter	Tones › Ringtones
    8287	Alternative Folk	Tones › Ringtones › Singer/Songwriter
    8288	Contemporary Folk	Tones › Ringtones › Singer/Songwriter
    8289	Contemporary Singer/Songwriter	Tones › Ringtones › Singer/Songwriter
    8290	Folk-Rock	Tones › Ringtones › Singer/Songwriter
    8291	New Acoustic	Tones › Ringtones › Singer/Songwriter
    8292	Traditional Folk	Tones › Ringtones › Singer/Songwriter
    8027	Soundtrack	Tones › Ringtones
    8293	Foreign Cinema	Tones › Ringtones › Soundtrack
    8294	Musicals	Tones › Ringtones › Soundtrack
    8295	Original Score	Tones › Ringtones › Soundtrack
    8296	Sound Effects	Tones › Ringtones › Soundtrack
    8297	Soundtrack	Tones › Ringtones › Soundtrack
    8298	TV Soundtrack	Tones › Ringtones › Soundtrack
    8376	Video Game	Tones › Ringtones › Soundtrack
    8028	Spoken Word	Tones › Ringtones
    8029	Vocal	Tones › Ringtones
    8299	Standards	Tones › Ringtones › Vocal
    8300	Traditional Pop	Tones › Ringtones › Vocal
    8301	Trot	Tones › Ringtones › Vocal
    8303	Vocal Pop	Tones › Ringtones › Vocal
    8030	Worldwide	Tones › Ringtones
    8309	Asia	Tones › Ringtones › Worldwide
    8310	Australia	Tones › Ringtones › Worldwide
    8311	Cajun	Tones › Ringtones › Worldwide
    8312	Calypso	Tones › Ringtones › Worldwide
    8313	Caribbean	Tones › Ringtones › Worldwide
    8314	Celtic	Tones › Ringtones › Worldwide
    8315	Celtic Folk	Tones › Ringtones › Worldwide
    8316	Contemporary Celtic	Tones › Ringtones › Worldwide
    8317	Dangdut	Tones › Ringtones › Worldwide
    8318	Dini	Tones › Ringtones › Worldwide
    8319	Europe	Tones › Ringtones › Worldwide
    8320	Fado	Tones › Ringtones › Worldwide
    8321	Farsi	Tones › Ringtones › Worldwide
    8322	Flamenco	Tones › Ringtones › Worldwide
    8323	France	Tones › Ringtones › Worldwide
    8325	Hawaii	Tones › Ringtones › Worldwide
    8326	Iberia	Tones › Ringtones › Worldwide
    8327	Indonesian Religious	Tones › Ringtones › Worldwide
    8328	Israeli	Tones › Ringtones › Worldwide
    8329	Japan	Tones › Ringtones › Worldwide
    8330	Klezmer	Tones › Ringtones › Worldwide
    8331	North America	Tones › Ringtones › Worldwide
    8332	Polka	Tones › Ringtones › Worldwide
    8336	Soca	Tones › Ringtones › Worldwide
    8337	South Africa	Tones › Ringtones › Worldwide
    8338	South America	Tones › Ringtones › Worldwide
    8339	Tango	Tones › Ringtones › Worldwide
    8340	Traditional Celtic	Tones › Ringtones › Worldwide
    8342	Worldbeat	Tones › Ringtones › Worldwide
    8343	Zydeco	Tones › Ringtones › Worldwide
    8063	Anime	Tones › Ringtones
    8064	Arabic	Tones › Ringtones
    8065	Arabic Pop	Tones › Ringtones › Arabic
    8066	Islamic	Tones › Ringtones › Arabic
    8067	Khaleeji	Tones › Ringtones › Arabic
    8426	Khaleeji Jalsat	Tones › Ringtones › Arabic › Khaleeji
    8427	Khaleeji Shailat	Tones › Ringtones › Arabic › Khaleeji
    8068	North African	Tones › Ringtones › Arabic
    8423	Levant	Tones › Ringtones › Arabic
    8424	Dabke	Tones › Ringtones › Arabic › Levant
    8425	Maghreb Rai	Tones › Ringtones › Arabic
    8076	Brazilian	Tones › Ringtones
    8077	Axé	Tones › Ringtones › Brazilian
    8078	Baile Funk	Tones › Ringtones › Brazilian
    8079	Bossa Nova	Tones › Ringtones › Brazilian
    8080	Choro	Tones › Ringtones › Brazilian
    8081	Forró	Tones › Ringtones › Brazilian
    8082	Frevo	Tones › Ringtones › Brazilian
    8083	MPB	Tones › Ringtones › Brazilian
    8084	Pagode	Tones › Ringtones › Brazilian
    8085	Samba	Tones › Ringtones › Brazilian
    8086	Sertanejo	Tones › Ringtones › Brazilian
    8090	Chinese	Tones › Ringtones
    8091	Chinese Classical	Tones › Ringtones › Chinese
    8092	Chinese Flute	Tones › Ringtones › Chinese
    8093	Chinese Opera	Tones › Ringtones › Chinese
    8094	Chinese Orchestral	Tones › Ringtones › Chinese
    8095	Chinese Regional Folk	Tones › Ringtones › Chinese
    8096	Chinese Strings	Tones › Ringtones › Chinese
    8097	Taiwanese Folk	Tones › Ringtones › Chinese
    8098	Tibetan Native Music	Tones › Ringtones › Chinese
    8099	Christian	Tones › Ringtones
    8100	CCM	Tones › Ringtones › Christian
    8101	Christian Metal	Tones › Ringtones › Christian
    8102	Christian Pop	Tones › Ringtones › Christian
    8103	Christian Rap	Tones › Ringtones › Christian
    8104	Christian Rock	Tones › Ringtones › Christian
    8105	Classic Christian	Tones › Ringtones › Christian
    8106	Contemporary Gospel	Tones › Ringtones › Christian
    8107	Gospel	Tones › Ringtones › Christian
    8108	Praise & Worship	Tones › Ringtones › Christian
    8109	Southern Gospel	Tones › Ringtones › Christian
    8110	Traditional Gospel	Tones › Ringtones › Christian
    8149	Disney	Tones › Ringtones
    8150	Easy Listening	Tones › Ringtones
    8151	Lounge	Tones › Ringtones › Easy Listening
    8152	Swing	Tones › Ringtones › Easy Listening
    8158	Fitness & Workout	Tones › Ringtones
    8159	Folk	Tones › Ringtones
    8447	Iraqi Folk	Tones › Ringtones › Folk
    8448	Khaleeji Folk	Tones › Ringtones › Folk
    8187	Indian	Tones › Ringtones
    8188	Bollywood	Tones › Ringtones › Indian
    8189	Devotional & Spiritual	Tones › Ringtones › Indian
    8190	Ghazals	Tones › Ringtones › Indian
    8191	Indian Classical	Tones › Ringtones › Indian
    8391	Carnatic Classical	Tones › Ringtones › Indian › Indian Classical
    8392	Hindustani Classical	Tones › Ringtones › Indian › Indian Classical
    8192	Indian Folk	Tones › Ringtones › Indian
    8193	Indian Pop	Tones › Ringtones › Indian
    8194	Regional Indian	Tones › Ringtones › Indian
    8196	Tamil	Tones › Ringtones › Indian › Regional Indian
    8197	Telugu	Tones › Ringtones › Indian › Regional Indian
    8379	Malayalam	Tones › Ringtones › Indian › Regional Indian
    8380	Kannada	Tones › Ringtones › Indian › Regional Indian
    8381	Marathi	Tones › Ringtones › Indian › Regional Indian
    8382	Gujarati	Tones › Ringtones › Indian › Regional Indian
    8383	Assamese	Tones › Ringtones › Indian › Regional Indian
    8384	Bhojpuri	Tones › Ringtones › Indian › Regional Indian
    8385	Haryanvi	Tones › Ringtones › Indian › Regional Indian
    8386	Odia	Tones › Ringtones › Indian › Regional Indian
    8387	Rajasthani	Tones › Ringtones › Indian › Regional Indian
    8388	Urdu	Tones › Ringtones › Indian › Regional Indian
    8389	Punjabi	Tones › Ringtones › Indian › Regional Indian
    8377	Punjabi Pop	Tones › Ringtones › Indian › Regional Indian › Punjabi
    8390	Bengali	Tones › Ringtones › Indian › Regional Indian
    8378	Rabindra Sangeet	Tones › Ringtones › Indian › Regional Indian › Bengali
    8195	Sufi	Tones › Ringtones › Indian
    8198	Instrumental	Tones › Ringtones
    8215	Karaoke	Tones › Ringtones
    8216	Korean	Tones › Ringtones
    8217	Korean Classical	Tones › Ringtones › Korean
    8218	Korean Trad Instrumental	Tones › Ringtones › Korean
    8219	Korean Trad Song	Tones › Ringtones › Korean
    8220	Korean Trad Theater	Tones › Ringtones › Korean
    8230	Marching Bands	Tones › Ringtones
    8236	Orchestral	Tones › Ringtones
    8304	African	Tones › Ringtones
    8305	Afrikaans	Tones › Ringtones › African
    8306	Afro-Beat	Tones › Ringtones › African
    8307	Afro-Pop	Tones › Ringtones › African
    8393	Afro House	Tones › Ringtones › African
    8394	Afro Soul	Tones › Ringtones › African
    8395	Afrobeats	Tones › Ringtones › African
    8396	Benga	Tones › Ringtones › African
    8397	Bongo-Flava	Tones › Ringtones › African
    8398	Coupé-Décalé	Tones › Ringtones › African
    8399	Gqom	Tones › Ringtones › African
    8400	Highlife	Tones › Ringtones › African
    8401	Kuduro	Tones › Ringtones › African
    8402	Kizomba	Tones › Ringtones › African
    8403	Kwaito	Tones › Ringtones › African
    8404	Mbalax	Tones › Ringtones › African
    8405	Ndombolo	Tones › Ringtones › African
    8406	Shangaan Electro	Tones › Ringtones › African
    8407	Soukous	Tones › Ringtones › African
    8408	Taarab	Tones › Ringtones › African
    8409	Zouglou	Tones › Ringtones › African
    8417	Maskandi	Tones › Ringtones › African
    8450	Alte	Tones › Ringtones › African
    8451	Amapiano	Tones › Ringtones › African
    8452	Afro-folk	Tones › Ringtones › African
    8453	Afro-fusion	Tones › Ringtones › African
    8454	African Dancehall	Tones › Ringtones › African
    8455	African Reggae	Tones › Ringtones › African
    50000141	Genge	Tones › Ringtones › African
    50000144	Chimurenga	Tones › Ringtones › African
    50000147	Fuji	Tones › Ringtones › African
    50000150	Kwassa	Tones › Ringtones › African
    50000153	Mapouka	Tones › Ringtones › African
    8333	Russian	Tones › Ringtones
    8334	Chanson in Russian	Tones › Ringtones › Russian
    8418	Romance in Russian	Tones › Ringtones › Russian
    8419	Bard in Russian	Tones › Ringtones › Russian
    8341	Turkish	Tones › Ringtones
    8308	Arabesque	Tones › Ringtones › Turkish
    8324	Halk	Tones › Ringtones › Turkish
    8335	Sanat	Tones › Ringtones › Turkish
    8410	Özgün	Tones › Ringtones › Turkish
    8411	Fantezi	Tones › Ringtones › Turkish
    8412	Religious	Tones › Ringtones › Turkish
    8368	Cuban	Tones › Ringtones
    8369	Mambo	Tones › Ringtones › Cuban
    8370	Chachacha	Tones › Ringtones › Cuban
    8371	Guajira	Tones › Ringtones › Cuban
    8372	Son	Tones › Ringtones › Cuban
    8373	Bolero	Tones › Ringtones › Cuban
    8374	Guaracha	Tones › Ringtones › Cuban
    8375	Timba	Tones › Ringtones › Cuban
    8428	Tarab	Tones › Ringtones
    8429	Iraqi Tarab	Tones › Ringtones › Tarab
    8430	Egyptian Tarab	Tones › Ringtones › Tarab
    8431	Khaleeji Tarab	Tones › Ringtones › Tarab
    8457	MZGenre.Tones.Ringtones.Horspiele	Tones › Ringtones
    50000123	Jewish Music	Tones › Ringtones
    50000126	Jewish Holidays	Tones › Ringtones › Jewish Music
    50000129	Klezmer	Tones › Ringtones › Jewish Music
    8054	Alert Tones	Tones
    8050	Sound Effects	Tones › Alert Tones
    8051	Dialogue	Tones › Alert Tones
    8052	Music	Tones › Alert Tones
    """#

    // TV Shows (mediaID: 32, 13 entries)
    private static let tvShowsTable = #"""
    32	TV Shows
    4000	Comedy	TV Shows
    4001	Drama	TV Shows
    4002	Animation	TV Shows
    4003	Action & Adventure	TV Shows
    4004	Classics	TV Shows
    4005	Kids & Family	TV Shows
    4006	Nonfiction	TV Shows
    4007	Reality & Nonfiction	TV Shows
    4008	Sci-Fi & Fantasy	TV Shows
    4009	Sports	TV Shows
    4010	Teens	TV Shows
    4011	Latino TV	TV Shows
    """#
}
