import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../controllers/game_controller.dart';
import '../controllers/auth_controller.dart';
import '../models/game_model.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GameController>();
    final authController = context.watch<AuthController>();
    final wishlist = controller.wishlistGames;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever_outlined),
            tooltip: 'Hapus Akun',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) {
                  return AlertDialog(
                    title: const Text('Hapus Akun?'),
                    content: const Text('Aksi ini tidak bisa dibatalkan. Semua data akan dihapus.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                      ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
                    ],
                  );
                },
              );
              if (ok == true) {
                final success = await context.read<AuthController>().deleteAccount();
                if (context.mounted) {
                  if (success) {
                    Navigator.pushReplacementNamed(context, '/login');
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal hapus akun')));
                  }
                }
              }
            },
          ),
          
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authController.logout();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (authController.currentUser != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () async {
                          final user = context.read<AuthController>().currentUser;
                          if (user == null) return;
                          final picker = ImagePicker();
                          final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
                          if (picked == null) return;
                          final bytes = await picked.readAsBytes();
                          final ext = picked.name.split('.').last.toLowerCase();
                          final url = await context.read<AuthController>().uploadAvatarBytes(bytes, ext.isEmpty ? 'jpg' : ext);
                          if (url == null) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal upload foto')));
                            }
                          }
                        },
                        child: CircleAvatar(
                          radius: 34,
                          backgroundColor: Colors.blue,
                          backgroundImage: (authController.currentUser!.avatar_url != null && authController.currentUser!.avatar_url!.isNotEmpty)
                              ? NetworkImage(authController.currentUser!.avatar_url!)
                              : null,
                          child: (authController.currentUser!.avatar_url == null || authController.currentUser!.avatar_url!.isEmpty)
                              ? Text(
                                  authController.currentUser!.username.substring(0, 1).toUpperCase(),
                                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              authController.currentUser!.fullName ?? authController.currentUser!.username,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '@${authController.currentUser!.username}',
                              style: const TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                            
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: 'Edit Profil',
                        onPressed: () {
                          final user = context.read<AuthController>().currentUser;
                          if (user == null) return;
                          final nameCtrl = TextEditingController(text: user.fullName ?? '');
                          final emailCtrl = TextEditingController(text: user.username);
                          final avatarCtrl = TextEditingController(text: user.avatar_url ?? '');
                          showDialog(
                            context: context,
                            builder: (ctx) {
                              return AlertDialog(
                                title: const Text('Edit Profil'),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: emailCtrl,
                                      readOnly: true,
                                      decoration: const InputDecoration(labelText: 'Email', helperText: 'Tidak bisa diubah'),
                                    ),
                                    TextField(controller: avatarCtrl, decoration: const InputDecoration(labelText: 'Avatar URL (opsional)')),
                                  ],
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
                                  ElevatedButton(
                                    onPressed: () async {
                                      final ok = await context.read<AuthController>().updateProfile(
                                            fullName: nameCtrl.text.isEmpty ? null : nameCtrl.text,
                                            avatarUrl: avatarCtrl.text.isEmpty ? null : avatarCtrl.text,
                                          );
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      if (!ok && context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal update profil')));
                                      }
                                    },
                                    child: const Text('Simpan'),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            Card(
              child: ListTile(
                leading: const Icon(Icons.rate_review_outlined),
                title: const Text('Saran & Kesan untuk mata kuliah PAM'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pushNamed(context, '/feedback'),
              ),
            ),
            const SizedBox(height: 16),
            ],
            const Text('Wishlist', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (wishlist.isEmpty)
              const Text('Belum ada game di wishlist')
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: wishlist.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final GameModel g = wishlist[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: g.thumbnail != null
                        ? Image.network(g.thumbnail!, width: 56, height: 56, fit: BoxFit.cover)
                        : const Icon(Icons.image_not_supported),
                    title: Text(g.title),
                    onTap: () => Navigator.pushNamed(context, '/detail', arguments: g),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        controller.toggleWishlist(g.id);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Removed from wishlist: ${g.title}')));
                      },
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}


