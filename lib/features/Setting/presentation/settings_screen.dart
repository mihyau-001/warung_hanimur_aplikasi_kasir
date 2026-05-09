import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  bool _isConnected = false;
  bool _isLoading = false; // Untuk indikator loading saat menyambung

  // Pengaturan Tambahan
  bool _autoCut = false;
  bool _autoOpenDrawer = false;

  @override
  void initState() {
    super.initState();
    _initBluetooth();
    // Cek status koneksi awal
    _checkCurrentStatus();
  }

  void _checkCurrentStatus() {
    bluetooth.isConnected.then((val) {
      if (mounted) setState(() => _isConnected = val!);
    });
  }

  Future<void> _initBluetooth() async {
    try {
      List<BluetoothDevice> devices = await bluetooth.getBondedDevices();
      if (mounted) {
        setState(() {
          _devices = devices;
        });
      }
    } catch (e) {
      debugPrint("Error Bluetooth: $e");
    }
  }

  // --- FUNGSI HUBUNGKAN JURUS FRESH START (ANTI GANTUNG) ---
  void _connect() async {
    if (_selectedDevice == null) return;

    setState(() => _isLoading = true);

    try {
      // 1. Cek apakah sistem merasa masih terhubung
      bool? alreadyConnected = await bluetooth.isConnected;

      if (alreadyConnected == true) {
        // 2. Jika iya, putus paksa dulu biar "Socket" Bluetooth di Android Reset
        await bluetooth.disconnect();
        // Kasih napas 0.5 detik agar sistem Bluetooth HP benar-benar siap
        await Future.delayed(const Duration(milliseconds: 500));
      }

      // 3. Baru tembak koneksi baru
      await bluetooth.connect(_selectedDevice!);
      
      if (mounted) {
        setState(() {
          _isConnected = true;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Printer Berhasil Terhubung!"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isConnected = false;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal Menghubungkan: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _disconnect() async {
    await bluetooth.disconnect();
    if (mounted) {
      setState(() {
        _isConnected = false;
        _selectedDevice = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Koneksi Printer Diputuskan")),
      );
    }
  }

  // --- FUNGSI SPESIFIK RPP02N ---

  void _testPrint() async {
    bool? isConnected = await bluetooth.isConnected;
    if (isConnected!) {
      // Gunakan UKURAN 1 agar tidak di-skip printer RPP02N
      bluetooth.printNewLine();
      bluetooth.printCustom("HANIMUR", 2, 1); 
      bluetooth.printCustom("Halal, Nikmat dan Murah", 1, 1);
      bluetooth.printCustom("Tes Printer Berhasil!", 1, 1);
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      if (_autoCut) bluetooth.paperCut(); 
    }
  }

  void _openCashDrawer() async {
    bool? isConnected = await bluetooth.isConnected;
    if (isConnected!) {
      // Perintah standar laci uang
      await bluetooth.printLeftRight("Membuka Laci...", "", 1); 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Pengaturan Printer', 
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D4633), 
        iconTheme: const IconThemeData(color: Colors.white), // Perbaikan warna tombol back
      ),
      body: _isLoading 
        ? const Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.green),
              SizedBox(height: 10),
              Text("Sedang menyambungkan ke printer...")
            ],
          ))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("PRINTER UTAMA", 
                    style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: _isConnected ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                            child: Icon(Icons.print, color: _isConnected ? Colors.green : Colors.grey),
                          ),
                          title: Text(_selectedDevice?.name ?? "Belum Dipilih", 
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(_selectedDevice?.address ?? "Bluetooth • Terputus"),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _isConnected ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(_isConnected ? "● TERHUBUNG" : "● TERPUTUS", 
                                style: TextStyle(color: _isConnected ? Colors.green : Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const Divider(),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isConnected ? _testPrint : null,
                                icon: const Icon(Icons.receipt_long, size: 18),
                                label: const Text("Tes Printer"),
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.black87),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isConnected ? _openCashDrawer : null,
                                icon: const Icon(Icons.outbox, size: 18),
                                label: const Text("Buka Laci"),
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.black87),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("DAFTAR PERANGKAT (PAIRED)", 
                        style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      onPressed: _initBluetooth, 
                      icon: const Icon(Icons.refresh, size: 16, color: Colors.green),
                      label: const Text("Pindai", style: TextStyle(color: Colors.green, fontSize: 12)),
                    )
                  ],
                ),

                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _devices.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      bool isThis = _selectedDevice?.address == _devices[index].address;
                      return ListTile(
                        leading: Icon(Icons.bluetooth, color: isThis && _isConnected ? Colors.green : Colors.grey),
                        title: Text(_devices[index].name ?? "Unknown"),
                        subtitle: Text(_devices[index].address ?? ""),
                        trailing: isThis && _isConnected 
                            ? const Icon(Icons.check_circle, color: Colors.green) 
                            : const Icon(Icons.chevron_right),
                        onTap: () {
                          setState(() => _selectedDevice = _devices[index]);
                          _connect();
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),
                const Text("PENGATURAN CETAK", 
                    style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text("Potong Kertas Otomatis", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        subtitle: const Text("Hanya berfungsi jika printer mendukung auto-cut.", style: TextStyle(fontSize: 11)),
                        value: _autoCut,
                        activeColor: Colors.green,
                        onChanged: (val) => setState(() => _autoCut = val),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text("Buka Laci Otomatis", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        subtitle: const Text("Laci akan terbuka otomatis setelah cetak struk.", style: TextStyle(fontSize: 11)),
                        value: _autoOpenDrawer,
                        activeColor: Colors.green,
                        onChanged: (val) => setState(() => _autoOpenDrawer = val),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),
                if (_isConnected)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _disconnect,
                      icon: const Icon(Icons.link_off, color: Colors.white),
                      label: const Text("PUTUSKAN KONEKSI PRINTER", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                const SizedBox(height: 40),
              ],
            ),
          ),
    );
  }
}