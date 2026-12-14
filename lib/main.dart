import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(const ClubetipApp());
}

const String scriptUrl = 'https://script.google.com/macros/s/AKfycbxzSWix_vNk3U13vC-7mw3ntTgbQyuKzTEFmbP4hGYKX9Jylo7reFK0r3jVu1JiON4WZw/exec';

class ClubetipApp extends StatelessWidget {
  const ClubetipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CLUBETIP',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        primaryColor: const Color(0xFF0F172A),
        colorScheme: ColorScheme.fromSwatch().copyWith(
          primary: const Color(0xFF0F172A),
          secondary: const Color(0xFFFFC107),
        ),
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _isLoading = true;
  List<dynamic> _pronosticos = [];
  List<dynamic> _vipData = [];
  List<dynamic> _resultados = [];

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  bool _isVipUnlocked = false;
  final String _adUnitId = 'ca-app-pub-3940256099942544/5224354917';

  @override
  void initState() {
    super.initState();
    _fetchData();
    _loadRewardedAd();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse(scriptUrl));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _pronosticos = data['pronosticos'] ?? [];
          _vipData = data['vip'] ?? [];
          _resultados = data['resultados'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          setState(() {
            _rewardedAd = ad;
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (error) {
          setState(() => _isAdLoaded = false);
        },
      ),
    );
  }

  void _showAdAndUnlock() {
    if (_rewardedAd != null && _isAdLoaded) {
      _rewardedAd!.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          setState(() => _isVipUnlocked = true);
        },
      );
    } else {
      setState(() => _isVipUnlocked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: const Row(
          children: [
            Icon(Icons.sports_soccer, color: Colors.amber),
            SizedBox(width: 8),
            Text('CLUBETIP', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : IndexedStack(
              index: _currentIndex,
              children: [
                _buildPronosticosTab(),
                _buildVipTab(),
                _buildResultadosTab(),
                _buildComunidadTab(),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFF0F172A),
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.sports_soccer), label: 'Pronósticos'),
          BottomNavigationBarItem(icon: Icon(Icons.star), label: 'VIP'),
          BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'Resultados'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Comunidad'),
        ],
      ),
    );
  }

  Widget _buildPronosticosTab() {
    if (_pronosticos.isEmpty) return const Center(child: Text('No hay partidos cargados.'));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pronosticos.length,
      itemBuilder: (context, index) {
        final item = _pronosticos[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${item['Liga'] ?? ''} • ${item['Hora'] ?? ''}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('${item['Partido'] ?? (item['Local'] != null ? "${item['Local']} vs ${item['Visitante']}" : "")}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Pronóstico: ${item['Pronóstico'] ?? item['Pronostico'] ?? ""}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('Cuota: ${item['Cuota'] ?? ""}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVipTab() {
    if (!_isVipUnlocked) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 70, color: Colors.amber),
              const SizedBox(height: 16),
              const Text('Apuesta Sugerida VIP', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Mira un video para desbloquear la combinada recomendada.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), padding: const EdgeInsets.all(14)),
                onPressed: _showAdAndUnlock,
                icon: const Icon(Icons.play_circle_fill, color: Colors.amber),
                label: const Text('VER ANUNCIO Y DESBLOQUEAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('🔥 Combinada VIP Desbloqueada', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          color: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SELECCIÓN RECOMENDADA:', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._vipData.map((v) => Text('• ${v['Partido'] ?? ""} → ${v['Pronóstico'] ?? v['Pronostico'] ?? ""} (Cuota ${v['Cuota'] ?? ""})', style: const TextStyle(color: Colors.white))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultadosTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.green.shade700, borderRadius: BorderRadius.circular(12)),
          child: const Center(child: Text('7 DE 8 ACIERTOS (87.5% ÉXITO)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
        ),
        const SizedBox(height: 14),
        ..._resultados.map((r) => Card(
          child: ListTile(
            title: Text('${r['Partido'] ?? ""}'),
            subtitle: Text('Pronóstico: ${r['Pronóstico'] ?? r['Pronostico'] ?? ""}'),
            trailing: Icon(r['Estado'] == 'Fallo' ? Icons.cancel : Icons.check_circle, color: r['Estado'] == 'Fallo' ? Colors.red : Colors.green),
          ),
        )),
      ],
    );
  }

  Widget _buildComunidadTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.people, size: 60, color: Color(0xFF0F172A)),
        const SizedBox(height: 12),
        const Text('Comunidad CLUBETIP', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0088CC), padding: const EdgeInsets.all(14)),
          onPressed: () => launchUrl(Uri.parse('https://t.me/+u4IeLNPjSStjYjkx')),
          icon: const Icon(Icons.send, color: Colors.white),
          label: const Text('ÚNETE A TELEGRAM (@CLUBETIP_COM)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
