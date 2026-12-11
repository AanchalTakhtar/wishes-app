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
    FocusScope.of(context).unfocus();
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

  void msg(String t) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t, style: const TextStyle(fontSize: 24)),
        ),
      );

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

  Widget bigTick(String label, bool value, void Function(bool) onChanged) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(
              value ? Icons.check_box : Icons.check_box_outline_blank,
              size: 56,
              color: Colors.pink.shade700,
            ),
            const SizedBox(width: 14),
            Text(
              label,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  ButtonStyle bigStyle(double h) => ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size.fromHeight(h)),
        textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    final name = nameCtrl.text.trim();
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: const Text(
          'Birthday Wishes 🎂',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: nameCtrl,
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Type name here',
              labelStyle: TextStyle(fontSize: 26),
              border: OutlineInputBorder(),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            ),
          ),
          const SizedBox(height: 12),
          bigTick('Cake image', wantCake, (v) => setState(() => wantCake = v)),
          bigTick('Wish image', wantWish, (v) => setState(() => wantWish = v)),
          const SizedBox(height: 12),
          FilledButton(
            style: bigStyle(84).copyWith(
              backgroundColor: const WidgetStatePropertyAll(Colors.green),
              textStyle: const WidgetStatePropertyAll(
                  TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
            ),
            onPressed: make,
            child: const Text('MAKE'),
          ),
          const SizedBox(height: 20),
          for (final it in results) ...[
            RepaintBoundary(
              key: it.key,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Image.asset(it.path,
                      width: double.infinity, fit: BoxFit.contain),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Stack(
                        children: [
                          // White outline (drawn first, behind)
                          Text(
                            'Dear $name',
                            style: TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              foreground: Paint()
                                ..style = PaintingStyle.stroke
                                ..strokeWidth = 8
                                ..strokeJoin = StrokeJoin.round
                                ..color = Colors.white,
                            ),
                          ),
                          // Black letters on top
                          Text(
                            'Dear $name',
                            style: TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: bigStyle(72),
              onPressed: () => share(it),
              icon: const Icon(Icons.share, size: 32),
              label: const Text('SHARE'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: bigStyle(68),
                    onPressed: () => save(it),
                    icon: const Icon(Icons.download, size: 30),
                    label: const Text('SAVE'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: bigStyle(68),
                    onPressed: () => redo(it),
                    icon: const Icon(Icons.refresh, size: 30),
                    label: const Text('REDO'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ],
      ),
    );
  }
}
