import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart'; 
import 'package:pdf/widgets.dart' as pw; 
import 'package:printing/printing.dart'; 
import 'dart:typed_data'; 
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart'; 
import '../../menu/data/menu_provider.dart';
import '../data/pos_provider.dart';
import 'dart:math';

import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:intl/intl.dart';

final activeCategoryProvider = StateProvider<String>((ref) => 'Semua');
final paymentMethodProvider = StateProvider<String>((ref) => 'Cash'); 
final cashReceivedProvider = StateProvider<int>((ref) => 0); 

class PosScreen extends ConsumerWidget {
  const PosScreen({Key? key}) : super(key: key);

  String _formatRp(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), 
      (Match m) => '${m[1]}.'
    );
  }

  String _getHari(int weekday) {
    const hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    return hari[weekday - 1];
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Makanan': return Colors.orange[800]!;
      case 'Minuman': return const Color(0xFF81D4FA); 
      case 'Paket': return const Color(0xFF1B5E20);   
      case 'Produk': return Colors.black;             
      default: return Colors.grey;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Makanan': return Icons.restaurant;
      case 'Minuman': return Icons.local_drink;
      case 'Paket': return Icons.fastfood;
      case 'Produk': return Icons.inventory_2;
      default: return Icons.shopping_bag;
    }
  }

  pw.Widget _separator() {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6),
      child: pw.Divider(color: PdfColors.black, borderStyle: pw.BorderStyle.dashed, thickness: 1.2),
    );
  }

  // --- PDF GENERATOR (UNTUK WA/SHARE) ---
  Future<Uint8List> _generateStrukPdf(List<CartItem> items, int subtotal, int diskon, int ppnPercent, int grandTotal, String paymentMethod, String noTransaksi, DateTime date, int finalBayar, int finalKembali) async {
    final pdf = pw.Document();
    int nominalPpn = ((max(0, subtotal - diskon)) * ppnPercent / 100).round();

    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.roll57,
      margin: const pw.EdgeInsets.all(2 * PdfPageFormat.mm), 
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start, 
          children: [
            pw.Center(child: pw.Text('HANIMUR', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold))),
            pw.Center(child: pw.Text('Halal, Nikmat, Murah', style: pw.TextStyle(fontSize: 8, fontStyle: pw.FontStyle.italic))),
            pw.SizedBox(height: 2),
            pw.Center(child: pw.Text('Jl. P. Antasari, Bandar Lampung', style: const pw.TextStyle(fontSize: 8))),
            _separator(),
            pw.Row(children: [pw.SizedBox(width: 40, child: pw.Text('No. Trx', style: const pw.TextStyle(fontSize: 8))), pw.Text(': $noTransaksi', style: const pw.TextStyle(fontSize: 8))]),
            pw.Row(children: [pw.SizedBox(width: 40, child: pw.Text('Tanggal', style: const pw.TextStyle(fontSize: 8))), pw.Text(': ${_getHari(date.weekday)}, ${DateFormat('dd MMM yyyy').format(date)}', style: const pw.TextStyle(fontSize: 8))]),
            pw.Row(children: [pw.SizedBox(width: 40, child: pw.Text('Jam', style: const pw.TextStyle(fontSize: 8))), pw.Text(': ${DateFormat('HH:mm').format(date)} WIB', style: const pw.TextStyle(fontSize: 8))]),
            _separator(),
            ...items.map((item) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(item.menu.name, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, 
                    children: [
                      pw.Text('${item.quantity} x ${_formatRp(item.menu.price)}', style: const pw.TextStyle(fontSize: 8)),
                      pw.Text('Rp ${_formatRp(item.menu.price * item.quantity)}', style: const pw.TextStyle(fontSize: 9)),
                    ]
                  ),
                ]
              )
            )).toList(),
            _separator(),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('Subtotal', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Rp ${_formatRp(subtotal)}', style: const pw.TextStyle(fontSize: 8)),
            ]),
            if (diskon > 0) pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('Diskon', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('-Rp ${_formatRp(diskon)}', style: const pw.TextStyle(fontSize: 8)),
            ]),
            if (ppnPercent > 0) pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('PPN ($ppnPercent%)', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('+Rp ${_formatRp(nominalPpn)}', style: const pw.TextStyle(fontSize: 8)),
            ]),
            pw.SizedBox(height: 4),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('TOTAL', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              pw.Text('Rp ${_formatRp(grandTotal)}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            ]),
            _separator(),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('Bayar ($paymentMethod)', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Rp ${_formatRp(finalBayar)}', style: const pw.TextStyle(fontSize: 8)),
            ]),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('Kembali', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Rp ${_formatRp(finalKembali)}', style: const pw.TextStyle(fontSize: 8)),
            ]),
            _separator(),
            pw.Center(child: pw.Text('Terima kasih sudah mampir!', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
            pw.SizedBox(height: 10),
          ]
        );
      }
    ));
    return await pdf.save(); 
  }

  // --- FUNGSI CETAK THERMAL FIKS (JEDA 0.3s + UKURAN FONT 1) ---
  Future<void> _cetakStrukThermal(BuildContext context, Map<String, dynamic> data, DateTime date, int finalBayar, int finalKembali) async {
    BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;
    bool? isConnected = await bluetooth.isConnected;

    if (isConnected == true) {
      final String noTrx = data['transaction_id']?.toString() ?? '-';
      final int subtotal = (data['subtotal'] ?? 0).toInt();
      final int grandTotal = (data['total_amount'] ?? 0).toInt();
      final int diskon = (data['diskon'] ?? 0).toInt();
      final int ppnPercent = (data['ppn_percent'] ?? 0).toInt();
      final String paymentMethod = data['payment_method']?.toString() ?? 'Cash';
      int nominalPpn = ((max(0, subtotal - diskon)) * ppnPercent / 100).round();

      bluetooth.printNewLine();
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("HANIMUR", 2, 1); 
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("Halal, Nikmat dan Murah", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("Jl. P. Antasari, Bandar Lampung", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("--------------------------------", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));

      bluetooth.printCustom("No Trx : $noTrx", 1, 0);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("Waktu  : ${date.day}-${date.month}-${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("--------------------------------", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));

      List items = data['items'] ?? [];
      for (var item in items) {
        String nama = item['name'];
        String qty = item['qty'].toString();
        String harga = _formatRp(item['price']);
        String totalItem = _formatRp(item['price'] * item['qty']);

        bluetooth.printCustom(nama, 1, 0); 
        await Future.delayed(const Duration(milliseconds: 300));
        
        bluetooth.printCustom("$qty x Rp $harga = Rp $totalItem", 1, 1);
        await Future.delayed(const Duration(milliseconds: 300));
      }

      bluetooth.printCustom("--------------------------------", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("Subtotal : Rp ${_formatRp(subtotal)}", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      if (diskon > 0) {
        bluetooth.printCustom("Diskon   : -Rp ${_formatRp(diskon)}", 1, 1);
        await Future.delayed(const Duration(milliseconds: 300));
      }
      if (ppnPercent > 0) {
        bluetooth.printCustom("PPN ($ppnPercent%): Rp ${_formatRp(nominalPpn)}", 1, 1);
        await Future.delayed(const Duration(milliseconds: 300));
      }
      
      bluetooth.printCustom("TOTAL    : Rp ${_formatRp(grandTotal)}", 1, 1); 
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("--------------------------------", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("Bayar ($paymentMethod): Rp ${_formatRp(finalBayar)}", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("Kembali  : Rp ${_formatRp(finalKembali)}", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("--------------------------------", 1, 1);
      await Future.delayed(const Duration(milliseconds: 300));
      
      bluetooth.printCustom("Terima kasih sudah mampir!", 1, 1);
      
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mencetak struk fiks...')));
      }
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal: Printer belum terhubung!'), backgroundColor: Colors.red)
        );
      }
    }
  }

  void _showSuccessDialog(BuildContext context, Map<String, dynamic> transactionData, Uint8List pdfBytes, String noTrx, DateTime date, List<CartItem> historyToPrint, int subtotal, int discount, int ppnPercent, int grandTotal, int finalBayar, int finalKembali, String currentPM) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Center(child: Text('Transaksi Sukses!', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Total: Rp ${_formatRp(grandTotal)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Kembali: Rp ${_formatRp(finalKembali)}', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 12)),
                icon: const Icon(Icons.print, size: 20),
                label: const Text('Cetak Struk Thermal', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => _cetakStrukThermal(context, transactionData, date, finalBayar, finalKembali),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal[700], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
                icon: const Icon(Icons.download, size: 20),
                label: const Text('Simpan Struk (PDF)'),
                onPressed: () => _simpanPdfLangsung(context, pdfBytes, noTrx),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.message, size: 18, color: Colors.green),
                  label: const Text('WhatsApp', style: TextStyle(color: Colors.green)),
                  onPressed: () => _kirimKeWhatsApp(noTrx, date, historyToPrint, subtotal, discount, ppnPercent, grandTotal, finalBayar, finalKembali, currentPM),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.close, size: 18, color: Colors.red),
                  label: const Text('Tutup', style: TextStyle(color: Colors.red)),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  void _kirimKeWhatsApp(String noTransaksi, DateTime date, List<CartItem> items, int subtotal, int diskon, int ppnPercent, int grandTotal, int bayar, int kembali, String paymentMethod) async {
    String textWa = "*HANIMUR*\nHalal, Nikmat dan Murah\n--------------------------------\nNo Trx: $noTransaksi\nWaktu: ${date.day}-${date.month}-${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}\n--------------------------------\n";
    for(var item in items) {
      textWa += "${item.menu.name}\n${item.quantity} x Rp ${_formatRp(item.menu.price)} = Rp ${_formatRp(item.menu.price * item.quantity)}\n";
    }
    textWa += "--------------------------------\nSubtotal: Rp ${_formatRp(subtotal)}\n";
    if(diskon > 0) textWa += "Diskon: -Rp ${_formatRp(diskon)}\n";
    if(ppnPercent > 0) textWa += "PPN ($ppnPercent%): Rp ${_formatRp(((max(0, subtotal - diskon)) * ppnPercent / 100).round())}\n";
    textWa += "*TOTAL: Rp ${_formatRp(grandTotal)}*\n";
    textWa += "--------------------------------\n";
    textWa += "Bayar ($paymentMethod): Rp ${_formatRp(bayar)}\n";
    textWa += "Kembali: Rp ${_formatRp(kembali)}\n";
    textWa += "--------------------------------\nTerima kasih sudah mampir!\n";
    
    final String encodedText = Uri.encodeComponent(textWa);
    final Uri url = Uri.parse('https://wa.me/?text=$encodedText');
    if (await canLaunchUrl(url)) await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> _simpanPdfLangsung(BuildContext context, Uint8List pdfBytes, String noTrx) async {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Menyiapkan file...')));
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Struk_$noTrx.pdf');
      await file.writeAsBytes(pdfBytes);
      await Share.shareXFiles([XFile(file.path)], text: 'Struk Transaksi Hanimur');
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
      }
    }
  }

  void _showInputDialog(BuildContext context, WidgetRef ref, String title, StateProvider<int> provider) {
    final controller = TextEditingController(text: ref.read(provider).toString());
    showDialog(context: context, builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(controller: controller, keyboardType: TextInputType.number, autofocus: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(onPressed: () { 
          ref.read(provider.notifier).state = int.tryParse(controller.text) ?? 0; 
          Navigator.pop(context); 
        }, child: const Text('Simpan'))
      ],
    ));
  }

  Widget _buildSummaryBox(BuildContext context, WidgetRef ref, String dialogTitle, String displayValue, IconData icon, StateProvider<int> provider, {Color? customColor}) {
    return InkWell(
      onTap: () => _showInputDialog(context, ref, dialogTitle, provider),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          border: Border.all(color: customColor ?? Colors.teal.shade300),
          borderRadius: BorderRadius.circular(10),
          color: (customColor ?? Colors.teal).withOpacity(0.05),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: customColor ?? Colors.teal[800]),
            const SizedBox(width: 4),
            Flexible(child: Text(displayValue, style: TextStyle(fontSize: 11, color: customColor ?? Colors.teal[900], fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuAsync = ref.watch(menuStreamProvider);
    final cartItems = ref.watch(cartProvider);
    final selectedCategory = ref.watch(activeCategoryProvider);
    final paymentMethod = ref.watch(paymentMethodProvider); 
    final cashReceived = ref.watch(cashReceivedProvider); 
    
    final subtotal = ref.watch(cartProvider.notifier).totalPrice;
    final discount = ref.watch(discountProvider);
    final ppnPercent = ref.watch(ppnProvider);
    final grandTotal = (max(0, subtotal - discount) * (1 + ppnPercent / 100)).round();
    
    final change = max(0, cashReceived - grandTotal);
    final categories = ['Semua', 'Makanan', 'Minuman', 'Paket', 'Produk'];

    return Scaffold(
      appBar: AppBar(title: const Text('Kasir Warung Hanimur'), backgroundColor: Colors.teal[800], foregroundColor: Colors.white, elevation: 0),
      body: Column(
        children: [
          Container(
            color: Colors.teal[800],
            padding: const EdgeInsets.only(bottom: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: categories.map((cat) {
                final isSelected = selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    showCheckmark: false,
                    onSelected: (s) => ref.read(activeCategoryProvider.notifier).state = cat,
                    selectedColor: Colors.white,
                    labelStyle: TextStyle(color: isSelected ? Colors.teal[800] : Colors.white),
                    backgroundColor: Colors.teal[700],
                  ),
                );
              }).toList()),
            ),
          ),

          Expanded(
            child: menuAsync.when(
              data: (menus) {
                final filteredMenus = selectedCategory == 'Semua' 
                  ? menus 
                  : menus.where((m) => m.category == selectedCategory).toList();
                
                filteredMenus.sort((a, b) {
                  int catComparison = a.category.compareTo(b.category);
                  if (catComparison != 0) return catComparison;
                  return a.name.compareTo(b.name);
                });

                if (filteredMenus.isEmpty) return const Center(child: Text('Menu tidak ditemukan.'));
                
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.72, crossAxisSpacing: 10, mainAxisSpacing: 10),
                  itemCount: filteredMenus.length,
                  itemBuilder: (context, index) {
                    final menu = filteredMenus[index];
                    final bool isOutOfStock = (menu.price == 0);

                    return Opacity(
                      opacity: isOutOfStock ? 0.5 : 1.0,
                      child: Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        child: InkWell(
                          onTap: isOutOfStock ? null : () => ref.read(cartProvider.notifier).addItem(menu),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_getCategoryIcon(menu.category), size: 35, color: _getCategoryColor(menu.category).withOpacity(0.6)),
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(menu.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center, maxLines: 2),
                              ),
                              Text('Rp ${_formatRp(menu.price)}', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 12)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: _getCategoryColor(menu.category), borderRadius: BorderRadius.circular(10)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(_getCategoryIcon(menu.category), size: 10, color: Colors.white),
                                    const SizedBox(width: 4),
                                    Text(menu.category, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white)),
                                  ],
                                ),
                              ),
                              if (isOutOfStock)
                                const Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Text('STOK KOSONG', style: TextStyle(color: Colors.red, fontSize: 9, fontWeight: FontWeight.bold)),
                                )
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Center(child: Text('Error: $e')),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20)), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cartItems.isNotEmpty)
                  SizedBox(
                    height: 50,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: cartItems.length,
                      itemBuilder: (context, index) {
                        final item = cartItems[index];
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(color: Colors.teal[50], borderRadius: BorderRadius.circular(10)),
                          child: Row(children: [
                            Text('${item.menu.name} x${item.quantity}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal)),
                            IconButton(icon: const Icon(Icons.cancel, size: 16, color: Colors.red), onPressed: () => ref.read(cartProvider.notifier).removeItem(item.menu))
                          ]),
                        );
                      },
                    ),
                  ),
                const Divider(),
                Row(children: [
                  Expanded(child: _buildSummaryBox(context, ref, 'Diskon', 'Disc: ${_formatRp(discount)}', Icons.discount, discountProvider)),
                  const SizedBox(width: 6),
                  Expanded(child: _buildSummaryBox(context, ref, 'PPN (%)', 'PPN: $ppnPercent%', Icons.receipt, ppnProvider)),
                  const SizedBox(width: 6),
                  Expanded(child: _buildSummaryBox(context, ref, 'Uang Bayar', 'Bayar: ${_formatRp(cashReceived)}', Icons.payments, cashReceivedProvider, customColor: Colors.blue[800])),
                ]),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: ['Cash', 'Transfer', 'QR Code'].map((m) {
                  final isS = paymentMethod == m;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2), 
                      child: ChoiceChip(
                        label: Text(m, style: TextStyle(fontSize: 11, color: isS ? Colors.white : Colors.black)), 
                        selected: isS, 
                        showCheckmark: false,
                        onSelected: (s) => ref.read(paymentMethodProvider.notifier).state = m, 
                        selectedColor: Colors.teal[700]
                      )
                    )
                  );
                }).toList()),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Kembalian:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text('Rp ${_formatRp(change)}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.red)),
                  ]),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    const Text('Total Tagihan:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text('Rp ${_formatRp(grandTotal)}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: Colors.teal)),
                  ]),
                ]),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700], minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: (cartItems.isEmpty || (paymentMethod == 'Cash' && cashReceived < grandTotal)) ? null : () async {
                    showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));
                    try {
                      final historyToPrint = List<CartItem>.from(cartItems);
                      final currentPM = ref.read(paymentMethodProvider);
                      final finalBayar = (currentPM == 'Cash') ? cashReceived : grandTotal;
                      final finalKembali = (currentPM == 'Cash') ? change : 0;
                      
                      final DateTime skrg = DateTime.now();
                      final String noTrx = "TRX-${skrg.year}${skrg.month.toString().padLeft(2,'0')}${skrg.day.toString().padLeft(2,'0')}${skrg.hour.toString().padLeft(2,'0')}${skrg.minute.toString().padLeft(2,'0')}${skrg.second.toString().padLeft(2,'0')}";
                      
                      final Map<String, dynamic> transactionData = {
                        'transaction_id': noTrx, 
                        'timestamp': FieldValue.serverTimestamp(), 
                        'subtotal': subtotal, 
                        'total_amount': grandTotal, 
                        'cash_received': finalBayar, 
                        'cash_change': finalKembali, 
                        'payment_method': currentPM,
                        'diskon': discount,           
                        'ppn_percent': ppnPercent,    
                        'items': cartItems.map((i) => {'name': i.menu.name, 'price': i.menu.price, 'qty': i.quantity}).toList(),
                      };

                      // 1. SIMPAN TRANSAKSI KE FIRESTORE
                      await FirebaseFirestore.instance.collection('transactions').add(transactionData);

                      // 2. FITUR POTONG STOK OTOMATIS (BATCH)
                      final batch = FirebaseFirestore.instance.batch();
                      for (var item in cartItems) {
                        final menuRef = FirebaseFirestore.instance.collection('menus').doc(item.menu.id); 
                        batch.update(menuRef, {
                          'stock': FieldValue.increment(-item.quantity) 
                        });
                      }
                      await batch.commit();

                      // 3. GENERATE STRUK PDF
                      final pdfBytes = await _generateStrukPdf(historyToPrint, subtotal, discount, ppnPercent, grandTotal, currentPM, noTrx, skrg, finalBayar, finalKembali);
                      
                      if (context.mounted) Navigator.pop(context); // Tutup Loading

                      final p = AudioPlayer(); await p.play(AssetSource('sounds/cengkareng.mp3'));
                      ref.read(cartProvider.notifier).clearCart();
                      ref.read(cashReceivedProvider.notifier).state = 0;

                      if (context.mounted) {
                        _showSuccessDialog(context, transactionData, pdfBytes, noTrx, skrg, historyToPrint, subtotal, discount, ppnPercent, grandTotal, finalBayar, finalKembali, currentPM);
                      }
                    } catch (e) { 
                      if (context.mounted) {
                        Navigator.pop(context); // Tutup Loading jika error
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal Memproses: $e')));
                      } 
                    }
                  },
                  child: const Text('PROSES TRANSAKSI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}