import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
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

class PosScreen extends ConsumerWidget {
  const PosScreen({Key? key}) : super(key: key);

  bool get isOwner {
    final currentUser = FirebaseAuth.instance.currentUser;
    return currentUser?.email == 'mihyaulumuddin001@gmail.com';
  }

  List<String> get daftarPetugas {
    if (isOwner) {
      return ['Owner'];
    } else {
      return ['Laras', 'Tati', 'Diah', 'Titin', 'Fadl'];
    }
  }

  String _formatRp(int number) {
    return number.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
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
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Divider(color: PdfColors.black, borderStyle: pw.BorderStyle.dashed, thickness: 1),
    );
  }

  // --- GENERATOR PDF ---
  Future<Uint8List> _generateStrukPdf(List<CartItem> items, int subtotal, int diskon, int ppnPercent, int grandTotal, String paymentMethod, String noTransaksi, DateTime date, int finalBayar, int finalKembali, String namaKasir) async {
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
            pw.Center(child: pw.Text('Halal, Nikmat, Murah', style: pw.TextStyle(fontSize: 7, fontStyle: pw.FontStyle.italic))),
            pw.Center(child: pw.Text('Jl. P. Antasari, Bandar Lampung', style: const pw.TextStyle(fontSize: 7))),
            _separator(),
            pw.Text('Kasir   : $namaKasir', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold)),
            pw.Text('No. Trx : $noTransaksi', style: const pw.TextStyle(fontSize: 7)),
            pw.Text('Waktu   : ${DateFormat('dd/MM/yy HH:mm').format(date)}', style: const pw.TextStyle(fontSize: 7)),
            _separator(),
            ...items.map((item) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(item.menu.name, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('${item.quantity} x ${_formatRp(item.menu.price)}', style: const pw.TextStyle(fontSize: 7)),
                      pw.Text('Rp ${_formatRp(item.menu.price * item.quantity)}', style: const pw.TextStyle(fontSize: 8)),
                    ]
                  ),
                ]
              )
            )).toList(),
            _separator(),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('Subtotal', style: const pw.TextStyle(fontSize: 7)), pw.Text('Rp ${_formatRp(subtotal)}', style: const pw.TextStyle(fontSize: 7))]),
            if (diskon > 0) pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('Diskon', style: const pw.TextStyle(fontSize: 7)), pw.Text('-Rp ${_formatRp(diskon)}', style: const pw.TextStyle(fontSize: 7))]),
            if (ppnPercent > 0) pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('PPN ($ppnPercent%)', style: const pw.TextStyle(fontSize: 7)), pw.Text('+Rp ${_formatRp(nominalPpn)}', style: const pw.TextStyle(fontSize: 7))]),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('TOTAL', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)), pw.Text('Rp ${_formatRp(grandTotal)}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold))]),
            _separator(),
            pw.Text('Bayar ($paymentMethod): Rp ${_formatRp(finalBayar)}', style: const pw.TextStyle(fontSize: 7)),
            pw.Text('Kembali: Rp ${_formatRp(finalKembali)}', style: const pw.TextStyle(fontSize: 7)),
            pw.SizedBox(height: 8),
            pw.Center(child: pw.Text('Terima kasih sudah mampir!', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold))),
          ]
        );
      }
    ));
    return await pdf.save();
  }

  // --- CETAK THERMAL (FIXED LOGIC) ---
  Future<void> _cetakStrukThermal(BuildContext context, Map<String, dynamic> data, DateTime date, int finalBayar, int finalKembali, String namaKasir) async {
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
      bluetooth.printCustom("HANIMUR", 2, 1);
      bluetooth.printCustom("Halal, Nikmat dan Murah", 1, 1);
      bluetooth.printCustom("Jl. P. Antasari, Bandar Lampung", 1, 1);
      bluetooth.printCustom("--------------------------------", 1, 1);
      bluetooth.printCustom("Kasir  : $namaKasir", 1, 0);
      bluetooth.printCustom("No Trx : $noTrx", 1, 0);
      bluetooth.printCustom("Waktu  : ${DateFormat('dd-MM-yyyy HH:mm').format(date)}", 1, 0);
      bluetooth.printCustom("--------------------------------", 1, 1);

      List items = data['items'] ?? [];
      for (var item in items) {
        bluetooth.printCustom("${item['name']}", 1, 0);
        bluetooth.printCustom("${item['qty']} x ${_formatRp(item['price'])} = ${_formatRp(item['price'] * item['qty'])}", 1, 0);
      }

      bluetooth.printCustom("--------------------------------", 1, 1);
      bluetooth.printCustom("Subtotal : Rp ${_formatRp(subtotal)}", 1, 0);
      if (diskon > 0) bluetooth.printCustom("Diskon   : -Rp ${_formatRp(diskon)}", 1, 0);
      if (ppnPercent > 0) bluetooth.printCustom("PPN($ppnPercent%): Rp ${_formatRp(nominalPpn)}", 1, 0);
      
      // Menggunakan ukuran font 1 (Normal) agar teks TOTAL tidak terpotong ke bawah
      bluetooth.printCustom("TOTAL    : Rp ${_formatRp(grandTotal)}", 1, 0); 
      
      bluetooth.printCustom("--------------------------------", 1, 1);
      bluetooth.printCustom("Bayar ($paymentMethod): Rp ${_formatRp(finalBayar)}", 1, 0);
      bluetooth.printCustom("Kembali  : Rp ${_formatRp(finalKembali)}", 1, 0);
      bluetooth.printCustom("--------------------------------", 1, 1);
      bluetooth.printCustom("Terima kasih sudah mampir!", 1, 1);
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mencetak struk...')));
    } else {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Printer belum terhubung!'), backgroundColor: Colors.red));
    }
  }

  void _kirimKeWhatsApp(String noTrx, DateTime date, List<CartItem> items, int total, int bayar, int kembali, String pm, String kasir) async {
    String textWa = "*HANIMUR*\nNo Trx: $noTrx\nKasir: $kasir\nTgl: ${DateFormat('dd/MM/yy HH:mm').format(date)}\n----------------\n";
    for(var item in items) {
      textWa += "${item.menu.name}\n${item.quantity} x Rp ${_formatRp(item.menu.price)} = Rp ${_formatRp(item.menu.price * item.quantity)}\n";
    }
    textWa += "----------------\n*TOTAL: Rp ${_formatRp(total)}*\nBayar ($pm): Rp ${_formatRp(bayar)}\nKembali: Rp ${_formatRp(kembali)}\nTerima kasih!";
    
    final Uri url = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(textWa)}');
    if (await canLaunchUrl(url)) await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> _simpanPdfLangsung(BuildContext context, Uint8List pdfBytes, String noTrx) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Struk_$noTrx.pdf');
      await file.writeAsBytes(pdfBytes);
      await Share.shareXFiles([XFile(file.path)], text: 'Struk Transaksi Hanimur');
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  void _showInputDialog(BuildContext context, WidgetRef ref, String title, StateProvider<int> provider) {
    final controller = TextEditingController(text: ref.read(provider).toString());
    showDialog(context: context, builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(controller: controller, keyboardType: TextInputType.number, autofocus: true, decoration: const InputDecoration(prefixText: 'Rp ')),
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
    final namaKasir = ref.watch(selectedCashierProvider);

    final subtotal = ref.watch(cartProvider.notifier).totalPrice;
    final discount = ref.watch(discountProvider);
    final ppnPercent = ref.watch(ppnProvider);
    final grandTotal = (max(0, subtotal - discount) * (1 + ppnPercent / 100)).round();
    final change = max(0, cashReceived - grandTotal);
    
    final categories = ['Semua', 'Makanan', 'Minuman', 'Paket', 'Produk'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir Warung Hanimur', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: namaKasir.isEmpty ? null : namaKasir,
                  hint: const Text("Pilih Petugas Kasir"),
                  isExpanded: true,
                  items: daftarPetugas.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value, style: const TextStyle(color: Colors.black87)),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    if (newValue != null) {
                      ref.read(selectedCashierProvider.notifier).state = newValue;
                    }
                  },
                ),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
            },
          )
        ],
      ),
      body: Column(
        children: [
          // Kategori Bar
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
                    onSelected: (s) => ref.read(activeCategoryProvider.notifier).state = cat,
                    selectedColor: Colors.white,
                    labelStyle: TextStyle(color: isSelected ? Colors.teal[800] : Colors.white),
                    backgroundColor: Colors.teal[700],
                  ),
                );
              }).toList()),
            ),
          ),

          // Menu Grid
          Expanded(
            child: menuAsync.when(
              data: (menus) {
                final urutanKategori = ['Makanan', 'Minuman', 'Paket', 'Produk'];
                List<dynamic> filteredMenus = selectedCategory == 'Semua' 
                  ? menus 
                  : menus.where((m) => m.category == selectedCategory).toList();

                if (selectedCategory == 'Semua') {
                  List<dynamic> sortedMenus = List.from(filteredMenus);
                  sortedMenus.sort((a, b) {
                    int indexA = urutanKategori.indexOf(a.category);
                    int indexB = urutanKategori.indexOf(b.category);
                    if (indexA == -1) indexA = 99;
                    if (indexB == -1) indexB = 99;
                    return indexA.compareTo(indexB);
                  });
                  filteredMenus = sortedMenus;
                }
                
                if (filteredMenus.isEmpty) return const Center(child: Text('Menu tidak ditemukan.'));
                
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, 
                    childAspectRatio: 0.8, 
                    crossAxisSpacing: 10, 
                    mainAxisSpacing: 10
                  ),
                  itemCount: filteredMenus.length,
                  itemBuilder: (context, index) {
                    final menu = filteredMenus[index];
                    final bool isOutOfStock = (menu.stock <= 0); 

                    return Opacity(
                      opacity: isOutOfStock ? 0.6 : 1.0,
                      child: Card(
                        elevation: 3,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        child: InkWell(
                          onTap: isOutOfStock ? () {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stok Habis!'), duration: Duration(seconds: 1)));
                          } : () => ref.read(cartProvider.notifier).addItem(menu),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_getCategoryIcon(menu.category), size: 30, color: _getCategoryColor(menu.category)),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Text(menu.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                              ),
                              Text('Rp ${_formatRp(menu.price)}', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text('Stok: ${menu.stock}', style: TextStyle(fontSize: 10, color: isOutOfStock ? Colors.red : Colors.grey[600])),
                              if (isOutOfStock) const Text('HABIS', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 10)),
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

          // Bottom Panel
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white, 
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)), 
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cartItems.isNotEmpty)
                  SizedBox(
                    height: 45,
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
                
                // BARIS METODE PEMBAYARAN
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center, 
                    children: ['Cash', 'Transfer', 'QR Code', 'Menu Tambahan'].map((m) {
                      final isS = paymentMethod == m;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4), 
                        child: ChoiceChip(
                          label: Text(m, style: TextStyle(fontSize: 11, color: isS ? Colors.white : Colors.black)), 
                          selected: isS, 
                          onSelected: (s) => ref.read(paymentMethodProvider.notifier).state = m, 
                          selectedColor: Colors.teal[700]
                        )
                      );
                    }).toList()
                  ),
                ),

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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700], 
                    minimumSize: const Size(double.infinity, 52), 
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                  ),
                  onPressed: (cartItems.isEmpty || (paymentMethod == 'Cash' && cashReceived < grandTotal)) ? null : () async {
                    if (namaKasir.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih petugas kasir dulu di bagian atas!'), backgroundColor: Colors.orange));
                      return;
                    }
                    
                    showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));
                    
                    try {
                      final historyToPrint = List<CartItem>.from(cartItems);
                      final currentPM = ref.read(paymentMethodProvider);
                      // Jika bukan Cash (Transfer/QR/Menu Tambahan), maka bayar dianggap lunas (sama dengan grandTotal)
                      final finalBayar = (currentPM == 'Cash') ? cashReceived : grandTotal;
                      final finalKembali = (currentPM == 'Cash') ? change : 0;
                      final DateTime skrg = DateTime.now();
                      final String noTrx = "TRX-${DateFormat('yyyyMMddHHmmss').format(skrg)}";
                      
                      final Map<String, dynamic> transactionData = {
                        'transaction_id': noTrx,
                        'timestamp': FieldValue.serverTimestamp(),
                        'cashier_name': namaKasir,
                        'subtotal': subtotal,
                        'total_amount': grandTotal,
                        'cash_received': finalBayar,
                        'cash_change': finalKembali,
                        'payment_method': currentPM,
                        'diskon': discount,
                        'ppn_percent': ppnPercent,
                        'items': cartItems.map((i) => {'name': i.menu.name, 'price': i.menu.price, 'qty': i.quantity}).toList(),
                        'createdAt': skrg,
                      };

                      final batch = FirebaseFirestore.instance.batch();
                      final trxRef = FirebaseFirestore.instance.collection('transactions').doc();
                      batch.set(trxRef, transactionData);

                      for (var item in cartItems) {
                        final menuRef = FirebaseFirestore.instance.collection('menus').doc(item.menu.id);
                        batch.update(menuRef, {
                          'stock': FieldValue.increment(-item.quantity)
                        });
                      }

                      await batch.commit();

                      final pdfBytes = await _generateStrukPdf(historyToPrint, subtotal, discount, ppnPercent, grandTotal, currentPM, noTrx, skrg, finalBayar, finalKembali, namaKasir);
                      
                      final p = AudioPlayer(); 
                      await p.play(AssetSource('sounds/cengkareng.mp3'));

                      if (context.mounted) Navigator.pop(context); 

                      ref.read(cartProvider.notifier).clearCart();
                      ref.read(cashReceivedProvider.notifier).state = 0;

                      if (context.mounted) {
                        _showSuccessDialog(context, transactionData, pdfBytes, noTrx, skrg, historyToPrint, subtotal, discount, ppnPercent, grandTotal, finalBayar, finalKembali, currentPM, namaKasir);
                      }
                    } catch (e) {
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red));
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

  void _showSuccessDialog(BuildContext context, Map<String, dynamic> transactionData, Uint8List pdfBytes, String noTrx, DateTime date, List<CartItem> historyToPrint, int subtotal, int discount, int ppnPercent, int grandTotal, int finalBayar, int finalKembali, String currentPM, String kasir) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Center(child: Text('Transaksi Sukses!', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Petugas: $kasir', style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('Total: Rp ${_formatRp(grandTotal)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            if (currentPM == 'Cash') Text('Kembali: Rp ${_formatRp(finalKembali)}', style: const TextStyle(fontSize: 18, color: Colors.red, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                icon: const Icon(Icons.print),
                label: const Text('Cetak Struk Thermal'),
                onPressed: () => _cetakStrukThermal(context, transactionData, date, finalBayar, finalKembali, kasir),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal[700], foregroundColor: Colors.white),
                icon: const Icon(Icons.download),
                label: const Text('Simpan Struk (PDF)'),
                onPressed: () => _simpanPdfLangsung(context, pdfBytes, noTrx),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.message, color: Colors.green),
                  label: const Text('WhatsApp', style: TextStyle(color: Colors.green)),
                  onPressed: () => _kirimKeWhatsApp(noTrx, date, historyToPrint, grandTotal, finalBayar, finalKembali, currentPM, kasir),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.close, color: Colors.red),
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
}