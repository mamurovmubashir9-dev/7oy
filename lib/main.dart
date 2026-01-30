import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';


void main() {
  runApp(const TapTapClone());
}

class TapTapClone extends StatelessWidget {
  const TapTapClone({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF050607),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E28A),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

/* =====================================================
   RATING SERVICE - Reytinglarni saqlash
   ===================================================== */

class RatingService {
  static Future<void> saveRating(String gameId, int rating) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('rating_$gameId', rating);
    debugPrint("✅ Rating saqlandi: $gameId = $rating");
  }
  
  static Future<int?> getRating(String gameId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('rating_$gameId');
  }
}

/* =====================================================
   IMAGE SERVICE - Picsum API + Caching
   ===================================================== */

class ImageService {
  static final Random _random = Random();
  
  // Rasmni saqlash
  static Future<void> _cacheImageUrl(String key, String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, url);
  }
  
  // Saqlangan rasmni olish
  static Future<String?> _getCachedImageUrl(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }
  
  static Future<String?> getImageUrl({String? query}) async {
    try {
      final response = await http.get(Uri.parse('https://picsum.photos/v2/list'));
      
      if (response.statusCode == 200) {
        final List<dynamic> photos = json.decode(response.body);
        
        if (photos.isEmpty) {
          debugPrint("❌ Rasmlar topilmadi");
          return null;
        }
        
        // Random rasm tanlash
        final randomIndex = _random.nextInt(photos.length);
        final photo = photos[randomIndex];
        
        // 800x400 rasm
        final id = photo['id'];
        return "https://picsum.photos/id/$id/800/400";
      } else {
        debugPrint("❌ Picsum API Error: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      debugPrint("❌ Picsum Exception: $e");
      return null;
    }
  }
  
  // Ma'lum ID uchun rasm olish (bir xil rasmni qayta ko'rsatish uchun)
  static Future<String?> getImageById(String imageId) async {
    final cacheKey = 'saved_image_$imageId';
    
    // Avval keshdan tekshirish
    final cached = await _getCachedImageUrl(cacheKey);
    if (cached != null) {
      debugPrint("✅ Saqlangan rasm topildi: $imageId");
      return cached;
    }
    
    // Yangi rasm olish va saqlash
    final url = await getImageUrl();
    if (url != null) {
      await _cacheImageUrl(cacheKey, url);
      debugPrint("✅ Rasm saqlandi: $imageId -> $url");
    }
    return url;
  }
}

/* =====================================================
   SPLASH SCREEN - Kirish oynasi
   ===================================================== */

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _scale = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _controller.forward();

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, __, ___) => const MainShell(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: ScaleTransition(
          scale: _scale,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                "TapTap",
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 8),
              Text(
                "to Share Your Games",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* =====================================================
   MAIN SHELL - Asosiy konteyner + Bottom Navigation
   ===================================================== */

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  final List<Widget> _pages = const [
    DiscoverScreen(),
    PlayScreen(),
    CenterScreen(),
    TavernScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF050607),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF00E28A),
        unselectedItemColor: Colors.white70,
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.apps_outlined),
            label: "Games",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.play_circle_outline),
            label: "Play",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.flash_on),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.forum_outlined),
            label: "Tavern",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: "Me",
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        elevation: 4,
        backgroundColor: const Color(0xFF00E28A),
        shape: const CircleBorder(),
        onPressed: () => setState(() => _index = 2),
        child: const Icon(Icons.flash_on, color: Colors.black),
      ),
    );
  }
}

/* =====================================================
   UMUMIY APP BAR
   ===================================================== */

PreferredSizeWidget buildMainAppBar(
  BuildContext context, {
  required String title,
}) {
  return AppBar(
    backgroundColor: const Color(0xFF050607),
    titleSpacing: 0,
    title: Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
    actions: [
      IconButton(
        icon: const Icon(Icons.notifications_none),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const InboxScreen()),
          );
        },
      ),
      const SizedBox(width: 4),
    ],
  );
}

/* =====================================================
   DISCOVER SCREEN - O'yinlarni kashf qilish
   ===================================================== */

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildMainAppBar(context, title: "Discover"),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: const [
          _SearchBar(),
          SizedBox(height: 12),
          _TabRow(tabs: ["Discover", "Top charts", "Calendar", "Gamelist"]),
          SizedBox(height: 12),
          _SecondaryTabRow(tabs: ["For you", "Editors' choice", "Arcade", "Strategy", "Casual"]),
          SizedBox(height: 12),
          NetworkBanner(imageId: "discover_banner"),
          SizedBox(height: 16),
          
          // Featured Game Card
          FeaturedGameCard(
            imageId: "featured_game_silt",
            logoUrl: "https://play-lh.googleusercontent.com/9yJpKXvhmxmMDKPPCFzCFdGzJ9KXvhmxmMDKPPCFzCFdGz",
            title: "SILT",
            subtitle: "Dive into a surreal ocean abyss in an atmospheric puzzle-adventure!",
          ),
          SizedBox(height: 16),
          
          // Lone Necromancer Card
          FeaturedGameCard(
            imageId: "featured_necromancer",
            logoUrl: "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTfuGX1bDM8Dzw349JQgi6jvxY8wMPJGnAeAw&s",
            title: "Lone Necromancer: Idle RPG",
            subtitle: "Become the strongest necromancer!",
            rating: "4.5",
            category: "Simulation",
          ),
          SizedBox(height: 16),
          
          GameCardGrid(count: 4, startIndex: 0),
        ],
      ),
    );
  }
}

/* =====================================================
   PLAY SCREEN - O'yinlar
   ===================================================== */

class PlayScreen extends StatelessWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildMainAppBar(context, title: "Play"),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: const [
          _TabRow(tabs: ["Games", "Recently"]),
          SizedBox(height: 12),
          GameCardGrid(count: 6, startIndex: 10),
        ],
      ),
    );
  }
}

/* =====================================================
   CENTER SCREEN - Markaziy sahifa
   ===================================================== */

class CenterScreen extends StatelessWidget {
  const CenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildMainAppBar(context, title: "Center"),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: const [
          _TabRow(tabs: ["For you", "Popular", "Indie"]),
          SizedBox(height: 12),
          NetworkBanner(imageId: "center_banner"),
          SizedBox(height: 16),
          GameCardGrid(count: 4, startIndex: 20),
        ],
      ),
    );
  }
}

/* =====================================================
   TAVERN SCREEN - Jamoa, Forum
   ===================================================== */

class TavernScreen extends StatelessWidget {
  const TavernScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildMainAppBar(context, title: "Tavern"),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: const [
          _TabRow(tabs: ["Following", "For you"]),
          SizedBox(height: 12),
          NetworkBanner(imageId: "tavern_banner"),
          SizedBox(height: 16),
          FeedCard(
            imageId: "feed_1",
            title: "Claws of Power – how I'm building progression in my cat RTS",
          ),
          SizedBox(height: 16),
          FeedCard(
            imageId: "feed_2",
            title: "How I balanced my new roguelike dungeon crawler",
          ),
        ],
      ),
    );
  }
}

/* =====================================================
   PROFILE SCREEN - Profil sahifasi
   ===================================================== */

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildMainAppBar(context, title: "Me"),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: const [
          _ProfileHeader(),
          SizedBox(height: 16),
          _TabRow(tabs: ["Installed", "Updates", "Pre‑registered"]),
          SizedBox(height: 12),
          InstalledGameTile(
            imageUrl: "https://upload.wikimedia.org/wikipedia/en/4/44/PlayerUnknown%27s_Battlegrounds_Mobile.webp",
            title: "PUBG Mobile",
            subtitle: "Installed • 2.1 GB",
            hasUpdate: true,
          ),
          InstalledGameTile(
            imageUrl: "https://static.wikia.nocookie.net/mobile-legends/images/f/fb/MLBB_icon.png/revision/latest?cb=20241013132437",
            title: "Mobile Legends: Bang Bang",
            subtitle: "Installed • 1.8 GB",
            hasUpdate: false,
          ),
          InstalledGameTile(
            imageUrl: "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTfuGX1bDM8Dzw349JQgi6jvxY8wMPJGnAeAw&s",
            title: "Memory game",
            subtitle: "Installed • 45 MB",
            hasUpdate: false,
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 26,
          backgroundColor: Colors.blue,
          child: Text(
            "S",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              "skukur respekt",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              "ID.646979924",
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ],
    );
  }
}

/* =====================================================
   INBOX SCREEN - Bildirishnomalar
   ===================================================== */

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Inbox"),
        backgroundColor: const Color(0xFF050607),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // TapTap header with logo
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Image.network(
                  "https://img2.tapimg.net/post/etag/lsCHzvhkLVOxCsI_f8Als4-pA9_V.png",
                  width: 40,
                  height: 40,
                  errorBuilder: (_, __, ___) => Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF00E28A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.notifications, color: Colors.black),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "TapTap Notifications",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF15171A)),
          
          // Notifications list
          Expanded(
            child: ListView(
              children: [
                _InboxTile(
                  icon: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.person_add,
                      color: Color(0xFF4CAF50),
                      size: 24,
                    ),
                  ),
                  title: "New Followers",
                  subtitle: "You have 5 new followers",
                  onTap: () {},
                ),
                const Divider(height: 1, indent: 76),
                
                _InboxTile(
                  icon: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF44336).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.favorite,
                      color: Color(0xFFF44336),
                      size: 24,
                    ),
                  ),
                  title: "Activities",
                  subtitle: "12 new activities",
                  onTap: () {},
                ),
                const Divider(height: 1, indent: 76),
                
                _InboxTile(
                  icon: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2196F3).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.campaign,
                      color: Color(0xFF2196F3),
                      size: 24,
                    ),
                  ),
                  title: "System Notifications",
                  subtitle: "Important updates available",
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InboxTile extends StatelessWidget {
  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _InboxTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.white38,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

/* =====================================================
   GAME DETAIL SCREEN - O'yin tafsilotlari
   ===================================================== */

class GameDetailScreen extends StatefulWidget {
  final String title;
  final String imageId;

  const GameDetailScreen({
    super.key,
    required this.title,
    required this.imageId,
  });

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends State<GameDetailScreen> {
  int _myRating = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRating();
  }

  Future<void> _loadRating() async {
    final rating = await RatingService.getRating(widget.imageId);
    setState(() {
      _myRating = rating ?? 0;
      _isLoading = false;
    });
  }

  Future<void> _setRating(int rating) async {
    await RatingService.saveRating(widget.imageId, rating);
    setState(() {
      _myRating = rating;
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Rating saved: $rating ⭐"),
          duration: const Duration(seconds: 1),
          backgroundColor: const Color(0xFF00E28A),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF050607),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Top section with logo and download button
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Game logo
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 70,
                    height: 70,
                    child: NetworkImageWidget(imageId: '${widget.imageId}_logo'),
                  ),
                ),
                const SizedBox(width: 12),
                
                // Game info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: const [
                          Icon(Icons.star, size: 14, color: Color(0xFF00E28A)),
                          SizedBox(width: 4),
                          Text(
                            "4.5",
                            style: TextStyle(fontSize: 12),
                          ),
                          SizedBox(width: 12),
                          Text(
                            "Simulation",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.android, size: 14, color: Colors.white70),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Download button
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E28A),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Download started..."),
                        duration: Duration(seconds: 2),
                        backgroundColor: Color(0xFF00E28A),
                      ),
                    );
                  },
                  child: const Text(
                    "Download",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Banner image
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: NetworkImageWidget(imageId: widget.imageId),
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Also available
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF15171A),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Text(
                    "Also available",
                    style: TextStyle(fontSize: 14),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.play_arrow, size: 20),
                  SizedBox(width: 4),
                  Icon(Icons.apple, size: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Action tugmalari
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ActionButton(
                  icon: Icons.bookmark_border,
                  label: "Wishlist",
                  onPressed: () {},
                ),
                _ActionButton(
                  icon: Icons.star_border,
                  label: "Played",
                  onPressed: () {},
                ),
                _ActionButton(
                  icon: Icons.share_outlined,
                  label: "Share",
                  onPressed: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Ratings & Reviews
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF15171A),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text(
                        "Ratings & Reviews",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Icon(Icons.keyboard_arrow_up),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "This game hasn't received enough ratings or reviews to display a summary.",
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // MY RATING
                  const Text(
                    "My Rating",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // YULDUZCHALAR
                  if (_isLoading)
                    const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF00E28A),
                      ),
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starNumber = index + 1;
                        final isFilled = starNumber <= _myRating;
                        
                        return GestureDetector(
                          onTap: () => _setRating(starNumber),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(
                              isFilled ? Icons.star : Icons.star_border,
                              size: 40,
                              color: isFilled 
                                  ? const Color(0xFF00E28A) 
                                  : Colors.white38,
                            ),
                          ),
                        );
                      }),
                    ),
                  const SizedBox(height: 16),
                  
                  // Players are saying
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF050607),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Stack(
                          children: const [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.orange,
                              child: Text("A", style: TextStyle(fontSize: 14)),
                            ),
                            Positioned(
                              left: 24,
                              child: CircleAvatar(
                                radius: 18,
                                backgroundColor: Colors.blue,
                                child: Text("B", style: TextStyle(fontSize: 14)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 40),
                        const Expanded(
                          child: Text(
                            "Players are saying...",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // About
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  "About this game",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  "Dive into a surreal ocean abyss in an atmospheric puzzle-adventure! "
                  "Experience stunning visuals and mind-bending challenges.",
                  style: TextStyle(
                    color: Colors.white70,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 28),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/* =====================================================
   UI COMPONENTS - Yordamchi widgetlar
   ===================================================== */

// Search Bar
class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF15171A),
        borderRadius: BorderRadius.circular(24),
      ),
      height: 40,
      child: Row(
        children: const [
          Icon(Icons.search, color: Colors.white54, size: 20),
          SizedBox(width: 8),
          Text(
            "Search games...",
            style: TextStyle(
              color: Colors.white54,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// Tab Row
class _TabRow extends StatelessWidget {
  final List<String> tabs;

  const _TabRow({required this.tabs});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, i) {
          final isFirst = i == 0;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isFirst ? const Color(0xFF00E28A) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isFirst ? Colors.transparent : Colors.white12,
              ),
            ),
            child: Text(
              tabs[i],
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isFirst ? Colors.black : Colors.white,
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: tabs.length,
      ),
    );
  }
}

// Secondary Tab Row
class _SecondaryTabRow extends StatelessWidget {
  final List<String> tabs;

  const _SecondaryTabRow({required this.tabs});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, i) {
          final isFirst = i == 0;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isFirst ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isFirst ? Colors.transparent : Colors.white24,
              ),
            ),
            child: Text(
              tabs[i],
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isFirst ? Colors.black : Colors.white70,
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: tabs.length,
      ),
    );
  }
}

/* =====================================================
   FEATURED GAME CARD - Banner ostidagi o'yin kartasi
   ===================================================== */

class FeaturedGameCard extends StatelessWidget {
  final String imageId;
  final String logoUrl;
  final String title;
  final String subtitle;
  final String? rating;
  final String? category;

  const FeaturedGameCard({
    super.key,
    required this.imageId,
    required this.logoUrl,
    required this.title,
    required this.subtitle,
    this.rating,
    this.category,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GameDetailScreen(
              title: title,
              imageId: imageId,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF15171A),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Image
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetworkImageWidget(imageId: imageId),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          "Game of the Day",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Game Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // Subtitle
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  
                  // Bottom Row: Logo + Info + Download
                  Row(
                    children: [
                      // Logo
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          logoUrl,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.grey[800],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.gamepad,
                              color: Colors.white38,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      
                      // Rating & Category
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (rating != null)
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    size: 14,
                                    color: Color(0xFF00E28A),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    rating!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (category != null) ...[
                                    const SizedBox(width: 8),
                                    const Text(
                                      "•",
                                      style: TextStyle(color: Colors.white54),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      category!,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.android,
                                    size: 14,
                                    color: Colors.white54,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      
                      // Download Button
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E28A),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Downloading $title..."),
                              duration: const Duration(seconds: 2),
                              backgroundColor: const Color(0xFF00E28A),
                            ),
                          );
                        },
                        child: const Text(
                          "Download",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* =====================================================
   NETWORK IMAGE WIDGET - Rasmlarni yuklash (Cached)
   ===================================================== */

class NetworkImageWidget extends StatefulWidget {
  final String? imageId;
  
  const NetworkImageWidget({
    super.key,
    this.imageId,
  });

  @override
  State<NetworkImageWidget> createState() => _NetworkImageWidgetState();
}

class _NetworkImageWidgetState extends State<NetworkImageWidget> {
  String? _imageUrl;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final url = widget.imageId != null
        ? await ImageService.getImageById(widget.imageId!)
        : await ImageService.getImageUrl();
        
    if (!mounted) return;
    setState(() {
      _imageUrl = url;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        color: const Color(0xFF15171A),
        child: const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF00E28A),
          ),
        ),
      );
    }
    
    if (_imageUrl == null) {
      return Container(
        color: const Color(0xFF15171A),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(
                Icons.broken_image_outlined,
                color: Colors.white38,
                size: 40,
              ),
              SizedBox(height: 8),
              Text(
                "No image",
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return Image.network(
      _imageUrl!,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: const Color(0xFF15171A),
          child: const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF00E28A),
            ),
          ),
        );
      },
      errorBuilder: (_, __, ___) => Container(
        color: const Color(0xFF15171A),
        child: const Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: Colors.white38,
            size: 40,
          ),
        ),
      ),
    );
  }
}

/* =====================================================
   BANNER - Katta rasm banner
   ===================================================== */

class NetworkBanner extends StatelessWidget {
  final String imageId;
  
  const NetworkBanner({
    super.key,
    required this.imageId,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GameDetailScreen(
              title: "Game of the Day",
              imageId: imageId,
            ),
          ),
        );
      },
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              NetworkImageWidget(imageId: imageId),
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    "Game of the Day",
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* =====================================================
   GAME CARD GRID - O'yinlar grid
   ===================================================== */

class GameCardGrid extends StatelessWidget {
  final int count;
  final int startIndex;

  const GameCardGrid({
    super.key,
    required this.count,
    this.startIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 16 / 11,
      ),
      itemBuilder: (_, i) {
        final gameIndex = startIndex + i;
        final title = "Game ${gameIndex + 1}";
        final imageId = "game_card_$gameIndex";
        
        return GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => GameDetailScreen(
                title: title,
                imageId: imageId,
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              color: const Color(0xFF15171A),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: NetworkImageWidget(imageId: imageId)),
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/* =====================================================
   INSTALLED GAME TILE - O'rnatilgan o'yinlar
   ===================================================== */

class InstalledGameTile extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String subtitle;
  final bool hasUpdate;

  const InstalledGameTile({
    super.key,
    required this.imageUrl,
    required this.title,
    required this.subtitle,
    this.hasUpdate = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF15171A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Logo rasm
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 60,
                    height: 60,
                    color: Colors.grey[800],
                    child: const Icon(Icons.gamepad, color: Colors.white38),
                  ),
                ),
              ),
              // Download badge
              if (hasUpdate)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00E28A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      "Download",
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          
          // Title va subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          
          // Play tugmasi
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFF00E28A),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Opening $title..."),
                  duration: const Duration(seconds: 1),
                  backgroundColor: const Color(0xFF00E28A),
                ),
              );
            },
            child: const Text(
              "Play",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* =====================================================
   FEED CARD - Tavern feed kartasi
   ===================================================== */

class FeedCard extends StatelessWidget {
  final String imageId;
  final String title;

  const FeedCard({
    super.key,
    required this.imageId,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GameDetailScreen(
              title: title,
              imageId: imageId,
            ),
          ),
        );
      },
      child: Card(
        color: const Color(0xFF15171A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Rasm
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: NetworkImageWidget(imageId: imageId),
              ),
            ),
            // Matn
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: const [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: Colors.blue,
                        child: Text(
                          "U",
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        "Username • 2 days ago",
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}