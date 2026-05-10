import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:csv/csv.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:fl_chart/fl_chart.dart';
import 'dart:math';

// Import untuk Web dan Mobile
import 'package:universal_html/html.dart' as html;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';

const Color hanimurYellow = Colors.amber;
const Color hanimurBlack = Colors.black;

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // Pengecekan Owner berdasarkan Email
  bool get isOwner {
    final currentUser = FirebaseAuth.instance.currentUser;
    return currentUser?.email == 'mihyaulumuddin001@gmail.com';
  }

  // Format Mata Uang Rupiah
  String _formatRp(dynamic number) {
    if (number == null) return "0";
    String val = number.toString();
    return val.replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
  }

  // --- FUNGSI CETAK ULANG THERMAL (VERSI FIKS) ---
  Future<void> _cetakStrukThermal(Map<String, dynamic> data) async {
    BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;
    bool? isConnected = await bluetooth.isConnected;

    if (isConnected == true) {
      // Ambil Data
      final String noTrx = data['transaction_id'] ?? '-';
      final String namaKasir = data['cashier_name'] ?? 'Kasir';
      final int subtotal = (data['subtotal'] ?? 0).toInt();
      final int grandTotal = (data['total_amount'] ?? 0).toInt();
      final int diskon = (data['diskon'] ?? 0).toInt();
      final int ppnPercent = (data['ppn_percent'] ?? 0).toInt();
      final String paymentMethod = data['payment_method'] ?? 'Cash';
      final int bayar = (data['cash_received'] ?? 0).toInt();
      final int kembali = (data['cash_change'] ?? 0).toInt();

      DateTime date = DateTime.now();
      if (data['timestamp'] != null) {
        date = (data['timestamp'] as Timestamp).toDate();
      }

      // Hitung PPN jika ada
      int nominalPpn = ((max(0, subtotal - diskon)) * ppnPercent / 100).round();

      // PROSES CETAK
      bluetooth.printNewLine();
      bluetooth.printCustom("HANIMUR (DUPLIKAT)", 2, 1);
      bluetooth.printCustom("Halal, Nikmat dan Murah", 1, 1);
      bluetooth.printCustom("Jl. P. Antasari, Bandar Lampung", 1, 1);
      bluetooth.printCustom("--------------------------------", 1, 1);

      bluetooth.printCustom("Kasir  : $namaKasir", 1, 0);
      bluetooth.printCustom("No Trx : $noTrx", 1, 0);
      bluetooth.printCustom(
          "Waktu  : ${DateFormat('dd/MM/yy HH:mm').format(date)}", 1, 0);
      bluetooth.printCustom("--------------------------------", 1, 1);

      List items = data['items'] ?? [];
      for (var item in items) {
        bluetooth.printCustom("${item['name']}", 1, 0);
        bluetooth.printCustom(
            "${item['qty']} x Rp ${_formatRp(item['price'])} = Rp ${_formatRp(item['price'] * item['qty'])}",
            1,
            0);
      }

      bluetooth.printCustom("--------------------------------", 1, 1);
      bluetooth.printCustom("Subtotal : Rp ${_formatRp(subtotal)}", 1, 0);
      if (diskon > 0) {
        bluetooth.printCustom("Diskon   : -Rp ${_formatRp(diskon)}", 1, 0);
      }
      if (ppnPercent > 0) {
        bluetooth.printCustom("PPN($ppnPercent%) : Rp ${_formatRp(nominalPpn)}", 1, 0);
      }
      bluetooth.printCustom("TOTAL    : Rp ${_formatRp(grandTotal)}", 1, 0);
      bluetooth.printCustom("--------------------------------", 1, 1);
      bluetooth.printCustom("Bayar ($paymentMethod): Rp ${_formatRp(bayar)}", 1, 0);
      bluetooth.printCustom("Kembali  : Rp ${_formatRp(kembali)}", 1, 0);
      bluetooth.printCustom("--------------------------------", 1, 1);
      bluetooth.printCustom("Struk Cetak Ulang", 1, 1);

      bluetooth.printNewLine();
      bluetooth.printNewLine();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Mencetak ulang struk...')));
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Gagal: Printer belum terhubung!'),
            backgroundColor: Colors.red));
      }
    }
  }

  // --- HAPUS TRANSAKSI ---
  void _deleteTransaction(String docId) {
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Hapus Transaksi?'),
              content: const Text(
                  'Apakah Bos yakin ingin menghapus data transaksi ini?\n\n(Data yang dihapus tidak bisa dikembalikan)'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('transactions')
                        .doc(docId)
                        .delete();
                    if (mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Transaksi berhasil dihapus.'),
                          backgroundColor: Colors.red));
                    }
                  },
                  child: const Text('Hapus', style: TextStyle(color: Colors.white)),
                ),
              ],
            ));
  }

  // --- EXPORT KE CSV ---
  Future<void> _downloadSpreadsheet(List<QueryDocumentSnapshot> docs) async {
    List<List<dynamic>> rows = [];
    rows.add(["ID Transaksi", "Kasir", "Tanggal", "Jam", "Total", "Metode", "Item"]);

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final DateTime? date = (data['timestamp'] as Timestamp?)?.toDate();
      String itemsDetail = (data['items'] as List?)
              ?.map((i) => "${i['name']} x${i['qty']}")
              .join("; ") ??
          "";

      rows.add([
        data['transaction_id'] ?? "-",
        data['cashier_name'] ?? "-",
        date != null ? DateFormat('dd/MM/yyyy').format(date) : "-",
        date != null ? DateFormat('HH:mm').format(date) : "-",
        data['total_amount'] ?? 0,
        data['payment_method'] ?? "Cash",
        itemsDetail,
      ]);
    }

    String csv = const ListToCsvConverter().convert(rows);
    final bytes = utf8.encode(csv);
    final namaFile =
        "Laporan_Hanimur_${DateFormat('ddMMyy_HHmm').format(DateTime.now())}.csv";

    if (kIsWeb) {
      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute("download", namaFile)
        ..click();
      html.Url.revokeObjectUrl(url);
    } else {
      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/$namaFile';
      final file = File(path);
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(path)], text: 'Laporan Pendapatan Hanimur');
    }
  }

  Widget _getBottomTitles(double value, TitleMeta meta) {
    const style = TextStyle(
        color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 10);
    String text;
    switch (value.toInt()) {
      case 0: text = 'SEN'; break;
      case 1: text = 'SEL'; break;
      case 2: text = 'RAB'; break;
      case 3: text = 'KAM'; break;
      case 4: text = 'JUM'; break;
      case 5: text = 'SAB'; break;
      case 6: text = 'MIN'; break;
      default: text = ''; break;
    }
    return Padding(
        padding: const EdgeInsets.only(top: 8.0), child: Text(text, style: style));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: const Text('Riwayat Pendapatan',
            style: TextStyle(fontWeight: FontWeight.bold, color: hanimurBlack)),
        backgroundColor: hanimurYellow,
        foregroundColor: hanimurBlack,
        elevation: 1,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('transactions')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('Belum ada transaksi.'));
          }

          final docs = snapshot.data!.docs;
          DateTime now = DateTime.now();
          int todayTotal = 0;
          int weekTotal = 0;
          int monthTotal = 0;

          List<double> weeklyChartData = List.filled(7, 0.0);
          DateTime startOfWeek = now.subtract(Duration(days: now.weekday - 1));
          startOfWeek = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);

          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            final DateTime? date = (data['timestamp'] as Timestamp?)?.toDate();
            int amount = (data['total_amount'] ?? 0).toInt();
            if (date == null) continue;

            if (date.day == now.day && date.month == now.month && date.year == now.year) {
              todayTotal += amount;
            }
            if (date.isAfter(startOfWeek.subtract(const Duration(seconds: 1))) &&
                date.isBefore(startOfWeek.add(const Duration(days: 7)))) {
              int dayIndex = date.weekday - 1;
              if (dayIndex >= 0 && dayIndex < 7) {
                weeklyChartData[dayIndex] += amount.toDouble();
                weekTotal += amount;
              }
            }
            if (date.month == now.month && date.year == now.year) {
              monthTotal += amount;
            }
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                // CARD RINGKASAN
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Pendapatan Hari Ini',
                                  style: TextStyle(fontSize: 12, color: Colors.grey)),
                              Text('Rp ${_formatRp(todayTotal)}',
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: hanimurBlack)),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.description, color: hanimurYellow, size: 32),
                            onPressed: () => _downloadSpreadsheet(docs),
                          )
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildMiniStat('Minggu Ini', weekTotal),
                          _buildMiniStat('Bulan Ini', monthTotal, alignEnd: true),
                        ],
                      ),
                    ],
                  ),
                ),

                // GRAFIK (OWNER ONLY)
                if (isOwner)
                  Container(
                    height: 250,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Grafik Mingguan',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),
                        Expanded(
                          child: BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              maxY: (weeklyChartData.reduce(max) * 1.2) <= 0
                                  ? 100000
                                  : weeklyChartData.reduce(max) * 1.2,
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: _getBottomTitles,
                                        reservedSize: 30)),
                                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              ),
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(show: false),
                              barGroups: List.generate(
                                  7,
                                  (i) => BarChartGroupData(x: i, barRods: [
                                        BarChartRodData(
                                            toY: weeklyChartData[i],
                                            color: hanimurYellow,
                                            width: 18,
                                            borderRadius: BorderRadius.circular(4))
                                      ])),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 20),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Riwayat Transaksi Terakhir',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                ),

                // LIST TRANSAKSI
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final String docId = docs[index].id;
                    final DateTime? date = (data['timestamp'] as Timestamp?)?.toDate();

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.white, borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: const CircleAvatar(
                            backgroundColor: Color(0xFFFFFDE7),
                            child: Icon(Icons.receipt_long, color: hanimurYellow)),
                        title: Text('Rp ${_formatRp(data['total_amount'])}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            date != null ? DateFormat('dd MMM yyyy • HH:mm').format(date) : "-",
                            style: const TextStyle(fontSize: 12)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.print, color: Colors.blue),
                              onPressed: () => _cetakStrukThermal(data),
                            ),
                            if (isOwner)
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteTransaction(docId),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMiniStat(String label, int value, {bool alignEnd = false}) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text('Rp ${_formatRp(value)}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      ],
    );
  }
}