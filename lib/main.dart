import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const VBCloudApp());

const navy = Color(0xFF091629);
const panel = Color(0xFF142943);
const blue = Color(0xFF347FF4);

class VBCloudApp extends StatelessWidget {
  const VBCloudApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'VB Cloud', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: navy, colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.dark)),
    home: const CloudHome(),
  );
}

Future<Directory> vault() async {
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}/VBCloudVault');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}
String sizeLabel(int n) {
  if (n < 1024) return '$n B';
  if (n < 1048576) return '${(n / 1024).toStringAsFixed(1)} KB';
  if (n < 1073741824) return '${(n / 1048576).toStringAsFixed(1)} MB';
  return '${(n / 1073741824).toStringAsFixed(2)} GB';
}

class CloudHome extends StatefulWidget {
  const CloudHome({super.key});
  @override State<CloudHome> createState() => _CloudHomeState();
}
class _CloudHomeState extends State<CloudHome> {
  int page = 0;
  @override Widget build(BuildContext context) {
    final screens = [const Dashboard(), const FileLibrary(), const BackupSettings(), const AboutPage()];
    return Scaffold(
      appBar: AppBar(title: const Row(children: [Icon(Icons.cloud_done, color: Color(0xFF76B5FF)), SizedBox(width: 9), Text('VB CLOUD', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1))])),
      body: IndexedStack(index: page, children: screens),
      bottomNavigationBar: NavigationBar(selectedIndex: page, onDestinationSelected: (v) => setState(() => page = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Files'),
          NavigationDestination(icon: Icon(Icons.backup_outlined), selectedIcon: Icon(Icons.backup), label: 'Backup'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'About'),
        ]),
    );
  }
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override State<Dashboard> createState() => _DashboardState();
}
class _DashboardState extends State<Dashboard> {
  int count = 0, bytes = 0;
  @override void initState() { super.initState(); refresh(); }
  Future<void> refresh() async {
    final d = await vault(); var c = 0, b = 0;
    await for (final e in d.list(recursive: true)) { if (e is File) { c++; b += await e.length(); } }
    if (mounted) setState(() { count = c; bytes = b; });
  }
  Future<void> importFiles() async {
    final picked = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (picked == null) return;
    final d = await vault(); var imported = 0;
    for (final f in picked.files) {
      if (f.path == null) continue;
      final safe = f.name.replaceAll(RegExp(r'[/\\\\]'), '_');
      await File(f.path!).copy('${d.path}/${DateTime.now().microsecondsSinceEpoch}_$safe');
      imported++;
    }
    await refresh();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$imported file(s) copied into your private VB Cloud demo vault.')));
  }
  Future<void> makeFolder() async {
    final c = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Create folder'), content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Folder name')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Create'))]));
    if (name == null || name.isEmpty || name.contains('/') || name.contains('..')) return;
    final d = await vault(); await Directory('${d.path}/$name').create(recursive: true); await refresh();
  }
  @override Widget build(BuildContext context) => RefreshIndicator(onRefresh: refresh, child: ListView(padding: const EdgeInsets.all(18), children: [
    Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(colors: [Color(0xFF174A91), Color(0xFF287FF5)])),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('YOUR STORAGE SPACE', style: TextStyle(color: Colors.white70, letterSpacing: 1)),
        const SizedBox(height: 10), const Text('1 TB', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white)),
        const Text('Simulated demo capacity — not remote cloud storage', style: TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 18), LinearProgressIndicator(value: 0, backgroundColor: Colors.white24, color: Colors.white),
        const SizedBox(height: 8), Text('${sizeLabel(bytes)} used locally • $count files', style: const TextStyle(color: Colors.white)),
      ])),
    const SizedBox(height: 18),
    Row(children: [Expanded(child: statCard('Files', '$count', Icons.folder_copy)), const SizedBox(width: 12), Expanded(child: statCard('Local vault', sizeLabel(bytes), Icons.sd_storage))]),
    const SizedBox(height: 22), const Text('Quick actions', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    actionTile(Icons.file_upload_outlined, 'Import files', 'Choose files using Android file picker', importFiles),
    actionTile(Icons.create_new_folder_outlined, 'Create folder', 'Organize your private demo vault', makeFolder),
    const SizedBox(height: 12),
    const Text('Demo mode: imported files are copied into this app’s private storage. No files are uploaded to the internet, and the 1 TB figure is illustrative.', style: TextStyle(color: Colors.white60, fontSize: 12)),
  ]));
}

Widget statCard(String label, String value, IconData icon) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: const Color(0xFF76B5FF)), const SizedBox(height: 12), Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12))]));
Widget actionTile(IconData icon, String title, String subtitle, VoidCallback action) => Card(color: panel, child: ListTile(leading: Icon(icon, color: const Color(0xFF76B5FF)), title: Text(title), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right), onTap: action));

class FileLibrary extends StatefulWidget {
  const FileLibrary({super.key});
  @override State<FileLibrary> createState() => _FileLibraryState();
}
class _FileLibraryState extends State<FileLibrary> {
  String query = '';
  Future<List<FileSystemEntity>> getEntries() async => (await vault()).list().toList();
  void reload() => setState(() {});
  Future<void> rename(FileSystemEntity entity) async {
    final old = entity.uri.pathSegments.last; final c = TextEditingController(text: old);
    final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text('Rename'), content: TextField(controller: c), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save'))]));
    if (name != null && name.isNotEmpty && !name.contains('/') && !name.contains('..')) { await entity.rename('${entity.parent.path}/$name'); reload(); }
  }
  @override Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.all(14), child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search your files', border: OutlineInputBorder()), onChanged: (v) => setState(() => query = v.toLowerCase()))),
    Expanded(child: FutureBuilder<List<FileSystemEntity>>(future: getEntries(), builder: (context, snap) {
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      final entries = snap.data!.where((e) => e.uri.pathSegments.last.toLowerCase().contains(query)).toList();
      if (entries.isEmpty) return const Center(child: Text('No files yet. Import files from Home.'));
      return ListView.builder(itemCount: entries.length, itemBuilder: (ctx, i) {
        final e = entries[i]; final dir = e is Directory; final name = e.uri.pathSegments.last;
        return ListTile(leading: Icon(dir ? Icons.folder : Icons.insert_drive_file_outlined, color: const Color(0xFF76B5FF)), title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(dir ? 'Folder' : 'Stored on this device'), trailing: PopupMenuButton<String>(onSelected: (v) async { if (v == 'rename') await rename(e); if (v == 'delete') { await e.delete(recursive: true); reload(); } }, itemBuilder: (_) => const [PopupMenuItem(value: 'rename', child: Text('Rename')), PopupMenuItem(value: 'delete', child: Text('Delete'))]));
      });
    })),
  ]);
}

class BackupSettings extends StatefulWidget {
  const BackupSettings({super.key});
  @override State<BackupSettings> createState() => _BackupSettingsState();
}
class _BackupSettingsState extends State<BackupSettings> {
  bool enabled = false, photos = true, videos = true, docs = true, wifi = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    setState(() { enabled = p.getBool('backup_enabled') ?? false; photos = p.getBool('backup_photos') ?? true; videos = p.getBool('backup_videos') ?? true; docs = p.getBool('backup_docs') ?? true; wifi = p.getBool('backup_wifi') ?? true; });
  }
  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('backup_enabled', enabled); await p.setBool('backup_photos', photos); await p.setBool('backup_videos', videos); await p.setBool('backup_docs', docs); await p.setBool('backup_wifi', wifi);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup preferences saved on this device.')));
  }
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('Backup preferences', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 6),
    const Text('Choose what a future VB Cloud backup service should protect.', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 12),
    SwitchListTile(title: const Text('Enable automatic backup'), subtitle: const Text('Preference only in this demo'), value: enabled, onChanged: (v) => setState(() => enabled = v)),
    const Divider(), SwitchListTile(title: const Text('Photos'), value: photos, onChanged: (v) => setState(() => photos = v)),
    SwitchListTile(title: const Text('Videos'), value: videos, onChanged: (v) => setState(() => videos = v)),
    SwitchListTile(title: const Text('Documents'), value: docs, onChanged: (v) => setState(() => docs = v)),
    SwitchListTile(title: const Text('Wi-Fi only'), value: wifi, onChanged: (v) => setState(() => wifi = v)),
    const SizedBox(height: 12), FilledButton.icon(onPressed: save, icon: const Icon(Icons.save), label: const Text('Save preferences')),
    const SizedBox(height: 12), const Text('Automatic background uploads are not active in this offline prototype.', style: TextStyle(color: Colors.amber, fontSize: 12)),
  ]);
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: const [
    CircleAvatar(radius: 34, child: Icon(Icons.cloud, size: 36)), SizedBox(height: 14),
    Center(child: Text('VB Cloud Demo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    Center(child: Text('Version 2.0 • Local prototype', style: TextStyle(color: Colors.white60))),
    SizedBox(height: 20),
    ListTile(leading: Icon(Icons.lock_outline), title: Text('Private local vault'), subtitle: Text('Files remain inside this app’s storage area.')),
    ListTile(leading: Icon(Icons.storage), title: Text('1 TB demonstration quota'), subtitle: Text('Illustrative only; no cloud capacity is provisioned.')),
    ListTile(leading: Icon(Icons.backup_outlined), title: Text('Backup preferences'), subtitle: Text('Saved locally; background backup is not active.')),
    ListTile(leading: Icon(Icons.info_outline), title: Text('About'), subtitle: Text('Built with Flutter and Dart. No Firebase or Supabase.')),
  ]);
}
