import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileController {
  final supabase = Supabase.instance.client;
  String? imageUrl;

  Future<void> upload() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    final userId = supabase.auth.currentUser?.id ?? 'manual-user';
    final ext = file.name.split('.').last.toLowerCase();
    final contentType = switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'application/octet-stream',
    };
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await supabase.storage.from('profile_pic').upload(
      path,
      File(file.path),
      fileOptions: FileOptions(upsert: true, contentType: contentType),
    );
    final url = supabase.storage.from('profile_pic').getPublicUrl(path);

    await supabase.from('profiles').update({'avatar_url': url}).eq('id', userId);
    
  }
}
