import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Birthday Wishes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.pink,
        useMaterial3: true,
        textTheme: const TextTheme(
          bodyLarge: TextStyle(fontSize: 22),
          bodyMedium: TextStyle(fontSize: 20),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class Item {
  final String kind; // 'cake' or 'wish'
  String path;
  final GlobalKey key = GlobalKey();
  Item(this.kind, this.path);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final nameCtrl = TextEditingController();
  final rand = Random();
  List<String> cakes = [];
  List<String> wishes = [];
  bool wantCake = true;
  bool wantWish = true;
  List<Item> results = [];

  @override
  void initState() {
    super.initState();
    loadLibrary();
  }

  Future<void> loadLibrary() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final all = manifest.listAssets();
    setState(() {
      cakes = all.where((p) => p.startsWith('assets/cakes/')).toList();
      wishes = all.where((p) => p.startsWith('assets/wishes/')).toList();
    });
  }

  String pick(List<String> list, {String? not}) {
    if (list.length == 1) return list.first;
    String p;
    do {
      p = list[rand.nextInt(list.length)];
    } while (p == not);
    return p;
  }

  void make() {
    if (nameCtrl.text.trim().isEmpty) {
      msg('Please type a name first');
      return;
    }
    final out = <Item>[];
    if (wantCake && cakes.isNotEmpty) out.add(Item('cake', pick(cakes)));
    if (wantWish && wishes.isNotEmpty) out.add(Item('wish', pick(wishes)));
    if (out.isEmpty) {
      msg('Please tick Cake or Wish');
      return;
    }
    setState(() => results = out);
  }

  void redo(Item it) {
    final list = it.kind == 'cake' ? cakes : wishes;
    setState(() => it.path = pick(list, not: it.path));
  }

  void msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<Uint8List> capture(Item it) async {
    final boundary =
        it.key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> save(Item it) async {
    try {
      final bytes = await capture(it);
      await Gal.putImageBytes(bytes);
      msg('Saved to your gallery!');
    } catch (e) {
      msg('Could not save. Please try again.');
    }
  }

  Future<void> share(Item it) async {
    try {
      final bytes = await capture(it);
      final dir = await getTemporaryDirectory();
      final file = File(
          '${dir.path}/wish_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)]);
    } catch (e) {
      msg('Could not share. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = nameCtrl.text.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Birthday Wishes 🎂')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: nameCtrl,
            style: const TextStyle(fontSize: 26),
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          CheckboxListTile(
            title: const Text('Cake image'),
            value: wantCake,
            onChanged: (v) => setState(() => wantCake = v!),
          ),
          CheckboxListTile(
            title: const Text('Wish image'),
            value: wantWish,
            onChanged: (v) => setState(() => wantWish = v!),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 64,
            child: FilledButton(
              onPressed: make,
              child: const Text('Make', style: TextStyle(fontSize: 26)),
            ),
          ),
          const SizedBox(height: 16),
          for (final it in results) ...[
            RepaintBoundary(
              key: it.key,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Image.asset(it.path, width: double.infinity, fit: BoxFit.contain),
                  Container(
                    width: double.infinity,
                    color: Colors.black54,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Dear $name',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => share(it),
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => save(it),
                    icon: const Icon(Icons.download),
                    label: const Text('Save'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => redo(it),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Redo'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }
}
