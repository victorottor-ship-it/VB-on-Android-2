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

class CloudHome extends StatelessWidget {
  const CloudHome({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: VBOSLauncher(),
  );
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


class DemoAppInfo {
  final String name;
  final IconData icon;
  final Color color;
  final String description;
  const DemoAppInfo(this.name, this.icon, this.color, this.description);
}

const demoApps = [
  DemoAppInfo('Browser', Icons.language, Color(0xFF4DA3FF), 'A local browser-style demo. Web browsing is not connected yet.'),
  DemoAppInfo('Cloud', Icons.cloud_outlined, Color(0xFF4DA3FF), 'Open your VB Cloud storage dashboard.'),
  DemoAppInfo('Backup', Icons.backup_outlined, Color(0xFF55C6A9), 'Manage backup preferences.'),
  DemoAppInfo('Gallery', Icons.photo_library, Color(0xFFE879A8), 'A preview area for photos stored in the VB Cloud demo vault.'),
  DemoAppInfo('Notes', Icons.sticky_note_2, Color(0xFFFFB74D), 'Write and save notes locally inside VB Cloud.'),
  DemoAppInfo('Calculator', Icons.calculate, Color(0xFF55C6A9), 'A simple working calculator.'),
  DemoAppInfo('Files', Icons.folder_copy, Color(0xFF75A7FF), 'Open the VB Cloud file library.'),
  DemoAppInfo('Music', Icons.headphones, Color(0xFFB28CFF), 'A placeholder for a future cloud music library.'),
  DemoAppInfo('Phone', Icons.call, Color(0xFF20C66B), 'Phone app interface preview.'),
  DemoAppInfo('Messages', Icons.chat_bubble, Color(0xFF3987F6), 'Messages app interface preview.'),
  DemoAppInfo('Camera', Icons.camera_alt, Color(0xFF59616D), 'Camera interface preview.'),
  DemoAppInfo('Calendar', Icons.calendar_month, Color(0xFF4285F4), 'Calendar app interface preview.'),
  DemoAppInfo('Clock', Icons.access_time, Color(0xFF6B72A8), 'Clock app interface preview.'),
  DemoAppInfo('Maps', Icons.map, Color(0xFF34A853), 'Maps app interface preview.'),
  DemoAppInfo('Settings', Icons.settings, Color(0xFF9AA9BC), 'Demo operating-system settings.'),
  DemoAppInfo('Store', Icons.store, Color(0xFFFF8B65), 'A preview of the future VB app store.'),
];

class VBOSLauncher extends StatefulWidget {
  const VBOSLauncher({super.key});
  @override State<VBOSLauncher> createState() => _VBOSLauncherState();
}

class _VBOSLauncherState extends State<VBOSLauncher> {
  String brand = 'VB';
  String model = 'VB Classic';
  bool loaded = false;
  late final PageController pageController = PageController();
  int currentPage = 0;

  static const samsungModels = ['Galaxy S Series', 'Galaxy Z Fold Series', 'Galaxy Z Flip Series', 'Galaxy A Series', 'Galaxy M Series'];
  static const iphoneModels = ['iPhone Pro Max', 'iPhone Pro', 'iPhone Plus', 'iPhone Standard', 'iPhone SE'];

  @override
  void initState() { super.initState(); loadStyle(); }

  @override
  void dispose() { pageController.dispose(); super.dispose(); }

  Future<void> loadStyle() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      brand = p.getString('vb_device_brand') ?? 'VB';
      model = p.getString('vb_device_model') ?? 'VB Classic';
      loaded = true;
    });
  }

  Future<void> chooseStyle() async {
    String selectedBrand = brand == 'VB' ? 'Samsung' : brand;
    String selectedModel = brand == 'Samsung' ? model : (brand == 'iPhone' ? model : samsungModels.first);
    final result = await showDialog<Map<String, String>>(context: context, builder: (ctx) {
      return StatefulBuilder(builder: (ctx, refreshDialog) {
        final models = selectedBrand == 'Samsung' ? samsungModels : iphoneModels;
        if (!models.contains(selectedModel)) selectedModel = models.first;
        return AlertDialog(
          title: const Text('Choose device appearance'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Choose the visual profile for your VB virtual device.'),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Samsung', label: Text('Samsung'), icon: Icon(Icons.phone_android)),
                ButtonSegment(value: 'iPhone', label: Text('iPhone'), icon: Icon(Icons.phone_iphone)),
              ],
              selected: {selectedBrand},
              onSelectionChanged: (v) => refreshDialog(() {
                selectedBrand = v.first;
                selectedModel = selectedBrand == 'Samsung' ? samsungModels.first : iphoneModels.first;
              }),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedModel,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Device category'),
              items: models.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (v) { if (v != null) refreshDialog(() => selectedModel = v); },
            ),
            const SizedBox(height: 10),
            const Text('This changes the virtual interface only. It does not install Samsung One UI or Apple iOS.', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, {'brand': selectedBrand, 'model': selectedModel}), child: const Text('Apply')),
          ],
        );
      });
    });
    if (result == null) return;
    final p = await SharedPreferences.getInstance();
    await p.setString('vb_device_brand', result['brand']!);
    await p.setString('vb_device_model', result['model']!);
    if (mounted) setState(() { brand = result['brand']!; model = result['model']!; });
  }

  void openApp(DemoAppInfo app) => openDemoApp(context, app);

  void showAppDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF17243A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * .72,
          child: Column(children: [
            const SizedBox(height: 12),
            Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(8))),
            const Padding(padding: EdgeInsets.all(18), child: Text('All apps', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700))),
            Expanded(child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              itemCount: demoApps.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 16, crossAxisSpacing: 10, childAspectRatio: .78),
              itemBuilder: (ctx, i) => _appIcon(demoApps[i], inDrawer: true),
            )),
          ]),
        ),
      ),
    );
  }

  void showQuickSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF17243A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Quick settings', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            _quickTile(Icons.wifi, 'Internet'), _quickTile(Icons.bluetooth, 'Bluetooth'),
            _quickTile(Icons.do_not_disturb, 'Do Not Disturb'), _quickTile(Icons.flashlight_on, 'Flashlight'),
          ]),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.settings, color: Colors.white),
            title: const Text('Device appearance', style: TextStyle(color: Colors.white)),
            subtitle: Text(loaded ? '$brand • $model' : 'Loading profile', style: const TextStyle(color: Colors.white60)),
            onTap: () { Navigator.pop(ctx); chooseStyle(); },
          ),
        ]),
      )),
    );
  }

  Widget _quickTile(IconData icon, String label) => Container(
    width: 145, padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF2B496C), borderRadius: BorderRadius.circular(17)),
    child: Row(children: [Icon(icon, color: Colors.white), const SizedBox(width: 8), Text(label, style: const TextStyle(color: Colors.white, fontSize: 12))]),
  );

  Widget _appIcon(DemoAppInfo app, {bool inDrawer = false}) => InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: () { if (inDrawer) Navigator.pop(context); openApp(app); },
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 57, height: 57,
        decoration: BoxDecoration(
          color: app.color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.22), blurRadius: 9, offset: const Offset(0, 3))],
        ),
        child: Icon(app.icon, color: Colors.white, size: 29),
      ),
      const SizedBox(height: 6),
      Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w500)),
    ]),
  );

  Widget _dockApp(String name) {
    final app = demoApps.firstWhere((a) => a.name == name, orElse: () => demoApps.first);
    return InkWell(
      onTap: () => openApp(app),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 57, height: 57,
        decoration: BoxDecoration(color: app.color, shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.22), blurRadius: 8, offset: const Offset(0, 3))]),
        child: Icon(app.icon, color: Colors.white, size: 29),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isApple = brand == 'iPhone';
    final pageCount = (demoApps.length / 12).ceil();
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: isApple
            ? const [Color(0xFF777B91), Color(0xFF34394F), Color(0xFF151B2B)]
            : const [Color(0xFF52718D), Color(0xFF243B57), Color(0xFF101A2B)],
        ),
      ),
      child: Stack(children: [
        Positioned(top: -90, right: -70, child: Container(width: 250, height: 250, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(.055)))),
        Positioned(bottom: 130, left: -90, child: Container(width: 240, height: 240, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.lightBlue.withOpacity(.07)))),
        SafeArea(child: Column(children: [
          GestureDetector(
            onTap: showQuickSettings,
            onVerticalDragEnd: (d) { if ((d.primaryVelocity ?? 0) > 150) showQuickSettings(); },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 7, 18, 5),
              child: Row(children: [
                Text(TimeOfDay.now().format(context), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                const Spacer(),
                const Icon(Icons.signal_cellular_alt, color: Colors.white, size: 16),
                const SizedBox(width: 5),
                const Icon(Icons.wifi, color: Colors.white, size: 16),
                const SizedBox(width: 7),
                const Icon(Icons.battery_5_bar, color: Colors.white, size: 19),
                const SizedBox(width: 3),
                IconButton(
                  onPressed: chooseStyle, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  icon: const Icon(Icons.tune, color: Colors.white70, size: 18),
                  tooltip: 'Choose device style',
                ),
              ]),
            ),
          ),
          Expanded(child: PageView.builder(
            controller: pageController,
            itemCount: pageCount,
            onPageChanged: (v) => setState(() => currentPage = v),
            itemBuilder: (context, page) {
              final start = page * 12;
              final end = (start + 12).clamp(0, demoApps.length);
              final appsOnPage = demoApps.sublist(start, end);
              return GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(17, 22, 17, 8),
                itemCount: appsOnPage.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4, mainAxisSpacing: 17, crossAxisSpacing: 9, childAspectRatio: .78,
                ),
                itemBuilder: (context, i) => _appIcon(appsOnPage[i]),
              );
            },
          )),
          Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 1),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(pageCount, (i) =>
              Container(margin: const EdgeInsets.symmetric(horizontal: 4), width: currentPage == i ? 8 : 6, height: 6,
                decoration: BoxDecoration(color: currentPage == i ? Colors.white : Colors.white38, shape: BoxShape.circle)))),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 5, 18, 10),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 13),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.10), borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withOpacity(.10))),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _dockApp('Phone'), _dockApp('Messages'), _dockApp('Camera'), _dockApp('Browser'),
              ]),
            ),
          ),
          GestureDetector(
            onTap: showAppDrawer,
            onVerticalDragEnd: (d) { if ((d.primaryVelocity ?? 0) < -120) showAppDrawer(); },
            child: Container(
              width: 108, height: 4, margin: const EdgeInsets.only(bottom: 5),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.9), borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ])),
      ]),
    );
  }
}
void openDemoApp(BuildContext context, DemoAppInfo app) {
  if (app.name == 'Cloud') {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('VB Cloud')), body: const Dashboard())));
    return;
  }
  if (app.name == 'Backup') {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Backup settings')), body: const BackupSettings())));
    return;
  }
  if (app.name == 'Settings') {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutPageScaffold()));
    return;
  }
  if (app.name == 'Files') {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(
      appBar: AppBar(title: const Text('VB Files')), body: const FileLibrary())));
    return;
  }
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => DemoAppScreen(app: app)));
}

class DemoAppScreen extends StatefulWidget {
  final DemoAppInfo app;
  const DemoAppScreen({super.key, required this.app});
  @override State<DemoAppScreen> createState() => _DemoAppScreenState();
}

class _DemoAppScreenState extends State<DemoAppScreen> {
  final note = TextEditingController();
  final browserSearch = TextEditingController();
  String result = '0';
  String first = '';
  String operation = '';
  bool startNew = true;

  @override
  void initState() { super.initState(); if (widget.app.name == 'Notes') loadNote(); }

  @override
  void dispose() { note.dispose(); browserSearch.dispose(); super.dispose(); }

  Future<void> loadNote() async {
    final p = await SharedPreferences.getInstance();
    note.text = p.getString('vb_os_note') ?? '';
  }

  Widget calculator() {
    Widget key(String label, {Color? color, VoidCallback? action}) => Expanded(child: Padding(padding: const EdgeInsets.all(5), child: SizedBox(height: 58, child: FilledButton(
      style: FilledButton.styleFrom(backgroundColor: color ?? panel, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      onPressed: action ?? () => setState(() {
        if (label == 'C') { result = '0'; first = ''; operation = ''; startNew = true; }
        else if (label == '+' || label == '−' || label == '×' || label == '÷') { first = result; operation = label; startNew = true; }
        else if (label == '=') {
          final a = double.tryParse(first) ?? 0, b = double.tryParse(result) ?? 0;
          double v = b;
          if (operation == '+') v = a + b;
          if (operation == '−') v = a - b;
          if (operation == '×') v = a * b;
          if (operation == '÷') v = b == 0 ? 0 : a / b;
          result = v.toString(); operation = ''; startNew = true;
        } else { result = startNew || result == '0' ? label : result + label; startNew = false; }
      }), child: Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))))));
    return Column(children: [
      Expanded(child: Align(alignment: Alignment.bottomRight, child: Padding(padding: const EdgeInsets.all(24), child: Text(result, style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w300))))),
      for (final row in [['7','8','9','÷'],['4','5','6','×'],['1','2','3','−'],['C','0','=','+']])
        Row(children: [for (final k in row) key(k, color: ['÷','×','−','+','=','C'].contains(k) ? blue.withValues(alpha: .65) : null)]),
      const SizedBox(height: 12),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Scaffold(
      appBar: AppBar(title: Row(children: [Icon(app.icon, color: app.color), const SizedBox(width: 10), Text(app.name)])),
      body: Builder(builder: (context) {
        if (app.name == 'Calculator') return calculator();
        if (app.name == 'Notes') {
          return Padding(padding: const EdgeInsets.all(18), child: Column(children: [
            Expanded(child: TextField(controller: note, expands: true, maxLines: null, minLines: null, decoration: const InputDecoration(hintText: 'Write your note here...', border: OutlineInputBorder()))),
            const SizedBox(height: 12), FilledButton.icon(onPressed: () async { final p = await SharedPreferences.getInstance(); await p.setString('vb_os_note', note.text); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Note saved on this device.'))); }, icon: const Icon(Icons.save), label: const Text('Save note')),
          ]));
        }
        if (app.name == 'Browser') return Padding(padding: const EdgeInsets.all(18), child: Column(children: [
          TextField(controller: browserSearch, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search or enter a web address', border: OutlineInputBorder())),
          const SizedBox(height: 18), const Icon(Icons.public, size: 64, color: Color(0xFF76B5FF)),
          const Text('VB Browser', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const Text('Browser interface preview. Internet navigation will be added in a later version.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
        ]));
        if (app.name == 'Gallery') return FutureBuilder<List<FileSystemEntity>>(future: vault().then((d) => d.list(recursive: true).where((e) => e is File).toList()), builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final images = snap.data!.where((e) => RegExp(r'\.(png|jpe?g|gif|webp)$', caseSensitive: false).hasMatch(e.path)).toList();
          if (images.isEmpty) return const Center(child: Text('No images in your VB Cloud demo vault yet.'));
          return GridView.count(crossAxisCount: 3, children: images.map((e) => Card(child: Center(child: Padding(padding: const EdgeInsets.all(6), child: Text(e.uri.pathSegments.last, maxLines: 2, overflow: TextOverflow.ellipsis))))).toList());
        });
        return ListView(padding: const EdgeInsets.all(18), children: [
          Icon(app.icon, size: 64, color: app.color), const SizedBox(height: 16),
          Text(app.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8), Text(app.description, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
          const SizedBox(height: 20),
          if (app.name == 'Settings') const Card(child: Column(children: [
            ListTile(leading: Icon(Icons.phone_android), title: Text('System'), subtitle: Text('VB OS demo environment')),
            ListTile(leading: Icon(Icons.cloud_outlined), title: Text('Cloud services'), subtitle: Text('Not connected in this demo')),
            ListTile(leading: Icon(Icons.shield_outlined), title: Text('Privacy'), subtitle: Text('Files stay in app-private storage')),
          ])),
          if (app.name == 'Store') const Card(child: ListTile(leading: Icon(Icons.apps), title: Text('VB App Store'), subtitle: Text('Demo catalogue coming soon'))),
          if (app.name == 'Music') const Card(child: ListTile(leading: Icon(Icons.headphones), title: Text('Cloud library'), subtitle: Text('No tracks are installed in this prototype'))),
        ]);
      }),
    );
  }
}

class AboutPageScaffold extends StatelessWidget {
  const AboutPageScaffold({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: const AboutPage(),
  );
}
