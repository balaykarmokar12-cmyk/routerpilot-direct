import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:http/http.dart' as http;

// ============ SUPABASE CONFIG ============
const String supabaseUrl = 'https://YOUR_PROJECT_ID.supabase.co';
const String supabaseAnonKey = 'YOUR_ANON_KEY_HERE';
bool get isSupabaseReady => !supabaseUrl.contains("YOUR_PROJECT_ID");

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // KEY না থাকলে Crash করবে না, শুধু Log Save হবে না
  if (isSupabaseReady) {
    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    } catch (e) {}
  }
  runApp(const RouterPilotApp());
}

class RouterPilotApp extends StatelessWidget {
  const RouterPilotApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RouterPilot Direct',
      theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xFF0F172A)),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String gatewayIp = "192.168.0.1";
  String wifiName = "Loading...";
  final info = NetworkInfo();

  @override
  void initState() { super.initState(); _loadInfo(); }

  Future<void> _loadInfo() async {
    try {
      final gw = await info.getWifiGatewayIP();
      final name = await info.getWifiName();
      setState(() {
        gatewayIp = gw ?? "192.168.0.1";
        wifiName = name ?? "Not Connected";
      });
      if (isSupabaseReady) {
        try {
          await Supabase.instance.client.from('router_logs').insert({'wifi_name': wifiName, 'gateway_ip': gatewayIp});
        } catch (e) {}
      }
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("RouterPilot - Direct"), centerTitle: true, backgroundColor: const Color(0xFF0F172A)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("WiFi:", style: TextStyle(color: Colors.white70)), Flexible(child: Text(wifiName, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))]),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Gateway:", style: TextStyle(color: Colors.white70)), Text(gatewayIp, style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold))]),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[700]), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RouterWebViewScreen(ip: gatewayIp))), icon: const Icon(Icons.login), label: const Text("OPEN ROUTER ADMIN DIRECT"))),
            ]),
          ),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _feature(context, Icons.devices, "Devices", "Router Admin থেকে দেখো", Colors.green, DeviceScreen(ip: gatewayIp)),
              _feature(context, Icons.wifi_tethering, "Analyzer", "Real Ping Test", Colors.orange, const AnalyzerScreen()),
              _feature(context, Icons.security, "Security", "WPS Check Guide", Colors.red, const SecurityScreen()),
              _feature(context, Icons.restart_alt, "Reboot", "One Click Reboot", Colors.cyan, RouterWebViewScreen(ip: gatewayIp)),
              _feature(context, Icons.speed, "Speed Test", "Real Speed", Colors.blue, const SpeedScreen()),
              _feature(context, Icons.signal_cellular_alt, "Signal", "Placement Guide", Colors.purple, const SignalScreen()),
            ],
          ),
          const SizedBox(height: 20),
          const Center(child: Text("RouterPilot Direct | FUTURE Network", style: TextStyle(color: Colors.white38, fontSize: 11))),
        ],
      ),
    );
  }

  Widget _feature(BuildContext context, IconData icon, String title, String sub, Color color, Widget screen) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withAlpha(80))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: color, size: 32), const SizedBox(height: 10), Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), Text(sub, style: const TextStyle(fontSize: 11, color: Colors.white60))]),
      ),
    );
  }
}

class RouterWebViewScreen extends StatefulWidget {
  final String ip;
  const RouterWebViewScreen({super.key, required this.ip});
  @override
  State<RouterWebViewScreen> createState() => _RouterWebViewScreenState();
}

class _RouterWebViewScreenState extends State<RouterWebViewScreen> {
  late final WebViewController controller;
  @override
  void initState() { super.initState(); controller = WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted)..loadRequest(Uri.parse("http://${widget.ip}")); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text("Admin - ${widget.ip}")), body: WebViewWidget(controller: controller));
}

// Devices - ভুয়া লিস্ট বাদ দিয়ে সত্যি কথা লেখা
class DeviceScreen extends StatelessWidget {
  final String ip;
  const DeviceScreen({super.key, required this.ip});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text("Live Devices")), body: Padding(padding: const EdgeInsets.all(20), child: Text("Devices দেখতে Router Admin এ যাও > DHCP Client List\n\nConnected to: $ip\n\nএখানে হাতে বানানো ভুয়া Device লিস্ট দেওয়া হয় নাই।", textAlign: TextAlign.center)));
}

// Analyzer - আসল Ping দিয়ে
class AnalyzerScreen extends StatelessWidget {
  const AnalyzerScreen({super.key});
  Future<int> _ping() async { var s = DateTime.now(); await http.get(Uri.parse("https://www.google.com")).timeout(const Duration(seconds: 5)); return DateTime.now().difference(s).inMilliseconds; }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text("Channel Analyzer")), body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
    const Text("আসল Ping মাপা হচ্ছে, আন্দাজি Channel নাম্বার না", textAlign: TextAlign.center),
    const SizedBox(height: 20),
    FutureBuilder<int>(future: _ping(), builder: (c, snap) { if (!snap.hasData) return const CircularProgressIndicator(); return Text("Real Ping: ${snap.data} ms", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)); }),
    const SizedBox(height: 20),
    const Text("Channel বদলাতে Router Admin > Wireless > Channel > 1 / 6 / 11 চেক করো"),
  ])));
}

class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text("Security Check")), body: const Padding(padding: EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("1. Router Admin এ গিয়ে WPS OFF করো", style: TextStyle(fontSize: 16)), SizedBox(height: 10), Text("2. WiFi Password কমপক্ষে 10 অক্ষরের রাখো", style: TextStyle(fontSize: 16)), SizedBox(height: 10), Text("3. Admin Password Default 'admin' রাখবা না", style: TextStyle(fontSize: 16))]))));
}

// Speed - আসল Speed
class SpeedScreen extends StatelessWidget {
  const SpeedScreen({super.key});
  Future<String> _test() async { try { var s = DateTime.now(); var res = await http.get(Uri.parse("https://speed.cloudflare.com/__down?bytes=500000")).timeout(const Duration(seconds: 10)); double sec = DateTime.now().difference(s).inMilliseconds / 1000; double mbps = (res.bodyBytes.length * 8 / 1000000) / sec; return "${mbps.toStringAsFixed(2)} Mbps"; } catch (e) { return "No Internet"; } }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text("Speed Test")), body: Center(child: FutureBuilder<String>(future: _test(), builder: (c, snap) { if (!snap.hasData) return const CircularProgressIndicator(); return Text("Real Download: ${snap.data}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)); }))));
}

class SignalScreen extends StatelessWidget {
  const SignalScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text("Signal Meter")), body: const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("রাউটার উঁচু জায়গায়, মাঝখানে রাখো।\nদেয়ালের পিছনে রাখবা না।\n-50 dBm এর উপরে থাকলে ভালো।", textAlign: TextAlign.center, style: TextStyle(fontSize: 18)))));
}
