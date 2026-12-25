import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

void main() => runApp(const MCImporter());

class MCImporter extends StatelessWidget {
  const MCImporter({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MC Mode Importer', debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark, useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF0B1018),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF65D6A5), brightness: Brightness.dark),
    ),
    home: const LibraryPage(),
  );
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  static const formats = {'jar', 'zip', 'mcaddon', 'mcpack', 'mcworld', 'mctemplate'};
  final List<File> files = [];
  bool loading = true;
  bool importing = false;
  String filter = 'All';

  Future<Directory> get library async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory(p.join(root.path, 'MCModeImporter', 'library'));
    await dir.create(recursive: true);
    return dir;
  }

  @override
  void initState() { super.initState(); refresh(); }

  String ext(File f) => p.extension(f.path).replaceFirst('.', '').toLowerCase();
  String edition(File f) {
    if (ext(f) == 'jar') return 'JAVA';
    if (['mcaddon', 'mcpack', 'mcworld', 'mctemplate'].contains(ext(f))) return 'BEDROCK';
    return 'JAVA / BEDROCK';
  }

  Future<void> refresh() async {
    try {
      final dir = await library;
      final found = dir.listSync().whereType<File>().where((f) => formats.contains(ext(f))).toList();
      found.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
      if (!mounted) return;
      setState(() { files..clear()..addAll(found); loading = false; });
    } catch (e) { message('Library error: $e'); if (mounted) setState(() => loading = false); }
  }

  Future<void> importFiles() async {
    if (importing) return;
    try {
      final picked = await FilePicker.platform.pickFiles(
        allowMultiple: true, withData: true, type: FileType.custom,
        allowedExtensions: formats.toList(),
      );
      if (picked == null) return;
      setState(() => importing = true);
      final dir = await library;
      var count = 0;
      for (final item in picked.files) {
        final extension = p.extension(item.name).replaceFirst('.', '').toLowerCase();
        if (!formats.contains(extension)) continue;
        Uint8List? data = item.bytes;
        if (data == null && item.path != null) data = await File(item.path!).readAsBytes();
        if (data == null) continue;
        final name = p.basename(item.name).replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
        var target = File(p.join(dir.path, name));
        if (await target.exists()) {
          final unique = DateTime.now().microsecondsSinceEpoch.toString();
          target = File(p.join(dir.path, unique + '_' + name));
        }
        await target.writeAsBytes(data, flush: true);
        count++;
      }
      await refresh();
      message('Imported $count file(s) into your library.');
    } catch (e) { message('Import failed: $e'); }
    finally { if (mounted) setState(() => importing = false); }
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> remove(File file) async {
    await file.delete();
    await refresh();
    message('Removed ' + p.basename(file.path));
  }

  String size(File f) {
    final n = f.lengthSync();
    if (n < 1024) return '$n B';
    if (n < 1048576) return (n / 1024).toStringAsFixed(1) + ' KB';
    return (n / 1048576).toStringAsFixed(1) + ' MB';
  }

  @override
  Widget build(BuildContext context) {
    final shown = files.where((f) {
      if (filter == 'Java') return edition(f) == 'JAVA';
      if (filter == 'Bedrock') return edition(f) == 'BEDROCK';
      if (filter == 'Other') return edition(f) == 'JAVA / BEDROCK';
      return true;
    }).toList();
    return Scaffold(
      body: SafeArea(child: RefreshIndicator(
        onRefresh: refresh,
        child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
          SliverPadding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            sliver: SliverList(delegate: SliverChildListDelegate([
              Row(children: [
                Container(width: 46, height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    gradient: const LinearGradient(colors: [Color(0xFF7BE5B6), Color(0xFF3AAE8A)])),
                  child: const Icon(Icons.view_in_ar_rounded, color: Color(0xFF07130F))),
                const SizedBox(width: 12),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('MC MODE', style: TextStyle(fontSize: 11, letterSpacing: 2.4, color: Color(0xFF75DDB1), fontWeight: FontWeight.w800)),
                  Text('Importer', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ])),
                IconButton(onPressed: refresh, icon: const Icon(Icons.refresh_rounded)),
              ]),
              const SizedBox(height: 28),
              Container(padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  gradient: const LinearGradient(colors: [Color(0xFF1D3A36), Color(0xFF17252E)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  border: Border.all(color: Colors.white.withValues(alpha: .08))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('YOUR CONTENT,\nONE PLACE.', style: TextStyle(fontSize: 25, height: 1.12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 9),
                  Text('Bring your Java mods and Bedrock packs together.', style: TextStyle(color: Colors.white.withValues(alpha: .7))),
                  const SizedBox(height: 20),
                  SizedBox(width: double.infinity, height: 54,
                    child: FilledButton.icon(
                      onPressed: importing ? null : importFiles,
                      icon: importing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_rounded),
                      label: Text(importing ? 'IMPORTING...' : 'IMPORT FILES', style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF76DDB2), foregroundColor: const Color(0xFF07130F), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    )),
                ])),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: formatCard('JAVA', '.jar mods', Icons.extension_rounded)),
                const SizedBox(width: 12),
                Expanded(child: formatCard('BEDROCK', 'Add-ons & worlds', Icons.view_in_ar_rounded)),
              ]),
              const SizedBox(height: 28),
              Row(children: [
                const Expanded(child: Text('Your library', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
                Text(files.length.toString() + ' FILES', style: const TextStyle(fontSize: 11, letterSpacing: 1, color: Color(0xFF8D9BAA))),
              ]),
              const SizedBox(height: 12),
              SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(
                children: ['All', 'Java', 'Bedrock', 'Other'].map((f) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(f), selected: filter == f,
                    onSelected: (_) => setState(() => filter = f),
                    selectedColor: const Color(0xFF285846),
                    backgroundColor: const Color(0xFF151E2A)),
                )).toList(),
              )),
            ]))),
          if (loading)
            const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
          else if (shown.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: Center(child: Padding(
              padding: const EdgeInsets.all(30),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.inventory_2_outlined, size: 48, color: Colors.white.withValues(alpha: .3)),
                const SizedBox(height: 12),
                const Text('Your library is empty', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('Import a .jar, .mcaddon, .mcpack, .mcworld or .zip file to get started.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .55))),
              ]),
            )))
          else
            SliverPadding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              sliver: SliverList(delegate: SliverChildBuilderDelegate((context, index) {
                final file = shown[index];
                final extension = ext(file);
                final icon = extension == 'jar' ? Icons.extension_rounded : extension == 'mcworld' ? Icons.public_rounded : Icons.inventory_2_rounded;
                return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(color: const Color(0xFF151E2A), borderRadius: BorderRadius.circular(17)),
                  child: Row(children: [
                    Container(width: 43, height: 43, decoration: BoxDecoration(color: const Color(0xFF244438), borderRadius: BorderRadius.circular(13)),
                      child: Icon(icon, color: const Color(0xFF8AE6BD))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.basename(file.path), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text(edition(file) + ' · ' + size(file), style: const TextStyle(fontSize: 10, color: Color(0xFF91A0AE))),
                    ])),
                    PopupMenuButton<String>(onSelected: (v) { if (v == 'remove') remove(file); },
                      itemBuilder: (_) => const [PopupMenuItem(value: 'remove', child: Text('Remove from library'))]),
                  ]),
                );
              }, childCount: shown.length)),
            ),
        ]),
      )),
    );
  }

  Widget formatCard(String title, String subtitle, IconData icon) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF151E2A), borderRadius: BorderRadius.circular(18)),
    child: Row(children: [
      Icon(icon, color: const Color(0xFF78DDB3), size: 23),
      const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(subtitle, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: .55))),
      ])),
    ]),
  );
}
