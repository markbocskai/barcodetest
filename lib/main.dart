import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';

void main() {
  runApp(const FoodScanApp());
}

class FoodScanApp extends StatelessWidget {
  const FoodScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FoodScan',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF18A879),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF101820),
        cardTheme: CardThemeData(
          color: const Color(0xFF1D2A36),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final barcodeController = TextEditingController();

  Map<String, dynamic>? product;

  bool loading = false;
  String? error;

  Future<void> searchProduct(String barcode) async {
    final code = barcode.trim();

    if (code.isEmpty) return;

    FocusScope.of(context).unfocus();

    setState(() {
      loading = true;
      error = null;
      product = null;
    });

    try {
      final uri = Uri.https(
        'world.openfoodfacts.org',
        '/api/v2/product/$code',
        {
          'fields':
              'code,product_name,product_name_hu,brands,quantity,'
              'image_url,nutriments,ingredients_text,'
              'ingredients_text_hu,allergens,traces,'
              'categories,nutriscore_grade,nova_group',
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'User-Agent': 'FoodScan/1.0',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
          'API hiba: ${response.statusCode}',
        );
      }

      final data = jsonDecode(response.body);

      if (data['status'] != 1 || data['product'] == null) {
        throw Exception(
          'A termék nem található az adatbázisban.',
        );
      }

      if (!mounted) return;

      setState(() {
        product = Map<String, dynamic>.from(data['product']);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> openScanner() async {
    final barcode = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const ScannerPage(),
      ),
    );

    if (!mounted || barcode == null) return;

    barcodeController.text = barcode;
    await searchProduct(barcode);
  }

  @override
  void dispose() {
    barcodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FoodScan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.all(16),
            child: Icon(Icons.restaurant_menu),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 850,
          ),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Food Product Explorer',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Olvasd be egy termék vonalkódját, '
                'és ismerd meg a tápértékeit.',
                style: TextStyle(
                  color: Colors.grey.shade400,
                ),
              ),
              const SizedBox(height: 25),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'TERMÉK KERESÉSE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: barcodeController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'Vonalkód megadása...',
                          prefixIcon: Icon(Icons.barcode_reader),
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: searchProduct,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: loading
                            ? null
                            : () => searchProduct(
                                  barcodeController.text,
                                ),
                        icon: const Icon(Icons.search),
                        label: const Text('TERMÉK KERESÉSE'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: loading ? null : openScanner,
                        icon: const Icon(
                          Icons.qr_code_scanner,
                        ),
                        label: const Text(
                          'BEOLVASÁS KAMERÁVAL',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(),
                  ),
                ),
              if (error != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      error!,
                      style: const TextStyle(
                        color: Colors.orangeAccent,
                      ),
                    ),
                  ),
                ),
              if (product != null) ProductDetails(product: product!),
              const SizedBox(height: 30),
              Center(
                child: Text(
                  'DATA SOURCE: OPEN FOOD FACTS',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 11,
                    letterSpacing: 1,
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

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  bool handled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vonalkód beolvasása'),
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (handled) return;

              final barcode = capture.barcodes.isEmpty
                  ? null
                  : capture.barcodes.first.rawValue;

              if (barcode == null || barcode.isEmpty) {
                return;
              }

              handled = true;

              Navigator.pop(context, barcode);
            },
          ),
          Center(
            child: Container(
              width: 280,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(
                  color: const Color(0xFF18A879),
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Positioned(
            bottom: 45,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Irányítsd a kamerát a termék vonalkódjára.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductDetails extends StatelessWidget {
  final Map<String, dynamic> product;

  const ProductDetails({
    super.key,
    required this.product,
  });

  String value(dynamic input) {
    if (input == null || input.toString().isEmpty) {
      return 'Nincs adat';
    }

    return input.toString();
  }

  Widget infoCard(
    String title,
    String amount,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: const Color(0xFF18A879),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              amount,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nutrition = product['nutriments'] as Map<String, dynamic>? ?? {};

    dynamic findNutrientValue(List<String> keys) {
      for (final key in keys) {
        final val = nutrition[key];
        if (val != null && val.toString().isNotEmpty) {
          return val;
        }
      }
      return null;
    }

    String formatNutrient(List<String> keys, String unit) {
      final amount = findNutrientValue(keys);

      if (amount == null) return 'Nincs adat';

      if (amount is num) {
        return '${amount.toStringAsFixed(1)} $unit';
      }

      final parsed = num.tryParse(amount.toString());
      if (parsed != null) {
        return '${parsed.toStringAsFixed(1)} $unit';
      }

      return '$amount $unit';
    }

    String getEnergy() {
      final kcal = findNutrientValue([
        'energy-kcal_100g',
        'energy-kcal_100ml',
        'energy-kcal',
        'energy-kcal_serving',
      ]);

      if (kcal != null) {
        final parsed = kcal is num ? kcal : num.tryParse(kcal.toString());
        if (parsed != null) {
          return '${parsed.toStringAsFixed(1)} kcal';
        }
      }

      final kj = findNutrientValue([
        'energy-kj_100g',
        'energy-kj_100ml',
        'energy_100g',
        'energy_100ml',
        'energy',
      ]);

      if (kj != null) {
        final parsed = kj is num ? kj : num.tryParse(kj.toString());
        if (parsed != null) {
          final converted = parsed / 4.184;
          return '${converted.toStringAsFixed(1)} kcal';
        }
      }

      return 'Nincs adat';
    }

    final name = value(
      product['product_name_hu'] ?? product['product_name'],
    );

    final imageUrl = product['image_url']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 30),
        const Text(
          'TERMÉK ADATAI',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: 15),
        if (imageUrl != null && imageUrl.startsWith('https://'))
          Center(
            child: Image.network(
              imageUrl,
              height: 180,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) {
                return const Icon(
                  Icons.fastfood,
                  size: 80,
                );
              },
            ),
          ),
        const SizedBox(height: 15),
        Text(
          name,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text('Márka: ${value(product['brands'])}'),
        Text('Kiszerelés: ${value(product['quantity'])}'),
        Text('Vonalkód: ${value(product['code'])}'),
        const SizedBox(height: 20),
        const Text(
          'TÁPÉRTÉK 100 G / 100 ML',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 550 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.5,
          children: [
            infoCard(
              'Energia',
              getEnergy(),
              Icons.local_fire_department,
            ),
            infoCard(
              'Fehérje',
              formatNutrient(
                ['proteins_100g', 'proteins_100ml', 'proteins', 'proteins_serving'],
                'g',
              ),
              Icons.fitness_center,
            ),
            infoCard(
              'Szénhidrát',
              formatNutrient(
                [
                  'carbohydrates_100g',
                  'carbohydrates_100ml',
                  'carbohydrates',
                  'carbohydrates_serving',
                ],
                'g',
              ),
              Icons.grain,
            ),
            infoCard(
              'Zsír',
              formatNutrient(
                ['fat_100g', 'fat_100ml', 'fat', 'fat_serving'],
                'g',
              ),
              Icons.water_drop,
            ),
            infoCard(
              'Cukor',
              formatNutrient(
                ['sugars_100g', 'sugars_100ml', 'sugars', 'sugars_serving'],
                'g',
              ),
              Icons.cake,
            ),
            infoCard(
              'Rost',
              formatNutrient(
                ['fiber_100g', 'fiber_100ml', 'fiber', 'fiber_serving'],
                'g',
              ),
              Icons.eco,
            ),
            infoCard(
              'Só',
              formatNutrient(
                ['salt_100g', 'salt_100ml', 'salt', 'salt_serving'],
                'g',
              ),
              Icons.restaurant,
            ),
            infoCard(
              'Telített zsír',
              formatNutrient(
                [
                  'saturated-fat_100g',
                  'saturated-fat_100ml',
                  'saturated-fat',
                  'saturated-fat_serving',
                ],
                'g',
              ),
              Icons.opacity,
            ),
          ],
        ),
        const SizedBox(height: 20),
        detailSection(
          'ÖSSZETEVŐK',
          product['ingredients_text_hu'] ?? product['ingredients_text'],
        ),
        detailSection(
          'ALLERGÉNEK',
          product['allergens'],
        ),
        detailSection(
          'NYOMOKBAN TARTALMAZHAT',
          product['traces'],
        ),
        detailSection(
          'KATEGÓRIÁK',
          product['categories'],
        ),
        detailSection(
          'NUTRI-SCORE',
          product['nutriscore_grade'],
        ),
        detailSection(
          'NOVA CSOPORT',
          product['nova_group'],
        ),
      ],
    );
  }

  Widget detailSection(
    String title,
    dynamic content,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF18A879),
              ),
            ),
            const SizedBox(height: 8),
            Text(value(content)),
          ],
        ),
      ),
    );
  }
}