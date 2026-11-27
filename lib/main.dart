import 'package:flutter/material.dart';
import 'models/user_model.dart';
import 'models/admin.dart';
import 'services/api_service.dart';
import 'services/admin_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Praktikum CRUD User & Admin',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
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

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<User> _users = [];
  List<Admin> _admins = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      final rawUsers = await ApiService.getUsers();
      final adminList = await AdminService.getAdmins();
      if (!mounted) return;
      setState(() {
        _users = rawUsers
            .map((e) => User.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        _admins = adminList;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Gagal memuat data: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==================== DIALOG DETAIL USER & ADMIN BY ID ====================

  Future<void> _showUserDetailDialog(int id) async {
    try {
      final rawUser = await ApiService.getUser(id);
      final user = User.fromJson(rawUser);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.person, color: Colors.indigo),
              const SizedBox(width: 8),
              Text('Detail User #${user.id}'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('ID', '${user.id}'),
              _detailRow('Nama', user.name),
              _detailRow('Email', user.email),
              _detailRow('Kota', user.city),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''), isError: true);
    }
  }

  Future<void> _showAdminDetailDialog(int id) async {
    try {
      final admin = await AdminService.getAdmin(id);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.admin_panel_settings, color: Colors.deepOrange),
              const SizedBox(width: 8),
              Text('Detail Admin #${admin.id}'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('ID', '${admin.id}'),
              _detailRow('Nama', admin.name),
              _detailRow('Email', admin.email),
              _detailRow('Department', admin.department),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(ctx);
                await _confirmDeleteAdmin(admin);
              },
              icon: const Icon(Icons.delete, size: 18),
              label: const Text('Hapus Admin'),
            ),
          ],
        ),
      );
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''), isError: true);
    }
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  // ==================== DIALOG CARI BERDASARKAN ID ====================

  void _showSearchByIdDialog() {
    final idController = TextEditingController();
    final isUserTab = _tabController.index == 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isUserTab
            ? 'Cari Detail User (GET by ID)'
            : 'Cari Detail Admin (GET by ID)'),
        content: TextField(
          controller: idController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Masukkan ID ${isUserTab ? 'User' : 'Admin'}',
            hintText: isUserTab ? 'Contoh: 1 atau 1692' : 'Contoh: 985',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final id = int.tryParse(idController.text.trim());
              if (id == null) {
                _showSnackBar('Masukkan angka ID yang valid', isError: true);
                return;
              }
              Navigator.pop(ctx);
              if (isUserTab) {
                _showUserDetailDialog(id);
              } else {
                _showAdminDetailDialog(id);
              }
            },
            child: const Text('Cari'),
          ),
        ],
      ),
    );
  }

  // ==================== OPERASI CRUD USER ====================

  void _showCreateUserDialog() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah User Baru (POST)\nID NIM: 1692'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final email = emailController.text.trim();
              if (name.isEmpty || email.isEmpty) {
                _showSnackBar('Nama dan Email wajib diisi', isError: true);
                return;
              }
              Navigator.pop(ctx);
              final created = await ApiService.createUser(name, email);
              await _loadAllData();
              _showSnackBar(
                'User "${created['name']}" ditambahkan dengan ID ${created['id']}',
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showUpdateUserDialog(User user) {
    final nameController = TextEditingController(text: user.name);
    final emailController = TextEditingController(text: user.email);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update User #${user.id} (PUT)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Baru',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Email Baru',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final email = emailController.text.trim();
              if (name.isEmpty || email.isEmpty) return;
              Navigator.pop(ctx);
              await ApiService.updateUser(user.id, name, email);
              await _loadAllData();
              _showSnackBar('PUT berhasil: User #${user.id} diperbarui');
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Future<void> _patchUserName(User user) async {
    try {
      final updated = await ApiService.patchUser(user.id, user.name);
      await _loadAllData();
      _showSnackBar('PATCH berhasil: ${updated['name']}');
    } catch (e) {
      _showSnackBar('Gagal PATCH: $e', isError: true);
    }
  }

  Future<void> _deleteUser(User user) async {
    final success = await ApiService.deleteUser(user.id);
    if (success) {
      await _loadAllData();
      _showSnackBar('User #${user.id} (${user.name}) berhasil dihapus');
    } else {
      _showSnackBar('Gagal menghapus User #${user.id}', isError: true);
    }
  }

  // ==================== OPERASI DELETE ADMIN ====================

  Future<void> _confirmDeleteAdmin(Admin admin) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Data Admin'),
        content: Text(
          'Yakin ingin menghapus Admin #${admin.id} (${admin.name}) dari departemen ${admin.department}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final deleted = await AdminService.deleteAdmin(admin.id);
      if (deleted) {
        await _loadAllData();
        _showSnackBar('Admin #${admin.id} (${admin.name}) berhasil dihapus');
      } else {
        _showSnackBar('Admin #${admin.id} tidak ditemukan', isError: true);
      }
    }
  }

  // ==================== BUILD UI ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen User & Admin'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            tooltip: 'Cari Detail by ID',
            icon: const Icon(Icons.search),
            onPressed: _showSearchByIdDialog,
          ),
          IconButton(
            tooltip: 'Reset Data Awal',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await ApiService.resetToDefault();
              await AdminService.resetToDefault();
              await _loadAllData();
              _showSnackBar('Data User & Admin dikembalikan ke awal');
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              icon: const Icon(Icons.people),
              text: 'Users (${_users.length})',
            ),
            Tab(
              icon: const Icon(Icons.admin_panel_settings),
              text: 'Admins (${_admins.length})',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildUserList(),
                _buildAdminList(),
              ],
            ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: _showCreateUserDialog,
              icon: const Icon(Icons.person_add),
              label: const Text('POST User (1692)'),
            )
          : null,
    );
  }

  Widget _buildUserList() {
    if (_users.isEmpty) {
      return const Center(child: Text('Belum ada data User.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final user = _users[index];
        final isNimUser = user.id == ApiService.nimUserId;

        return Card(
          elevation: isNimUser ? 3 : 1,
          color: isNimUser ? Colors.indigo.shade50 : null,
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            onTap: () => _showUserDetailDialog(user.id),
            leading: CircleAvatar(
              backgroundColor: isNimUser ? Colors.indigo : Colors.blueGrey,
              foregroundColor: Colors.white,
              child: Text(
                '${user.id}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              user.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${user.email}\nKota: ${user.city}'),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'detail') _showUserDetailDialog(user.id);
                if (value == 'put') _showUpdateUserDialog(user);
                if (value == 'patch') _patchUserName(user);
                if (value == 'delete') _deleteUser(user);
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'detail',
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('Detail (GET ID)'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'put',
                  child: ListTile(
                    leading: Icon(Icons.edit, color: Colors.orange),
                    title: Text('Edit Nama & Email (PUT)'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'patch',
                  child: ListTile(
                    leading: Icon(Icons.auto_fix_high, color: Colors.blue),
                    title: Text('Tambah "- Flutter Developer" (PATCH)'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete, color: Colors.red),
                    title: Text('Hapus User (DELETE)'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAdminList() {
    if (_admins.isEmpty) {
      return const Center(child: Text('Belum ada data Admin.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _admins.length,
      itemBuilder: (context, index) {
        final admin = _admins[index];
        final isNimAdmin = admin.id == AdminService.primaryAdminId;

        return Card(
          elevation: isNimAdmin ? 3 : 1,
          color: isNimAdmin ? Colors.orange.shade50 : null,
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            onTap: () => _showAdminDetailDialog(admin.id),
            leading: CircleAvatar(
              backgroundColor:
                  isNimAdmin ? Colors.deepOrange : Colors.teal.shade700,
              foregroundColor: Colors.white,
              child: Text(
                '${admin.id}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              admin.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${admin.email}\nDept: ${admin.department}'),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Detail Admin (GET ID)',
                  icon: const Icon(Icons.visibility, color: Colors.indigo),
                  onPressed: () => _showAdminDetailDialog(admin.id),
                ),
                IconButton(
                  tooltip: 'Hapus Admin (DELETE)',
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _confirmDeleteAdmin(admin),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}