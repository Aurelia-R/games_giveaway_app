import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/game_controller.dart';
import '../models/game_model.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {

  @override
  Widget build(BuildContext context) {
    final GameModel g = ModalRoute.of(context)!.settings.arguments as GameModel;
    final controller = context.watch<GameController>();
    final originalPrice = controller.formatOriginalPrice(g.worth);
    final wished = controller.wishlistIds.contains(g.id);

    Future<void> launchGiveaway() async {
      if (g.openGiveawayUrl == null || g.openGiveawayUrl!.isEmpty) return;
      try {
        final urlString = g.openGiveawayUrl!;
        final url = urlString.startsWith('http') ? Uri.parse(urlString) : Uri.parse('https://$urlString');
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('URL tidak valid')));
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            actions: [
              IconButton(
                icon: Icon(wished ? Icons.favorite : Icons.favorite_border, color: wished ? Colors.red : null),
                onPressed: () => controller.toggleWishlist(g.id),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (g.thumbnail != null)
                    Image.network(g.thumbnail!, fit: BoxFit.cover)
                  else
                    const ColoredBox(color: Colors.black12),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Expanded(
                      child: Text(
                        g.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((g.description ?? '').isNotEmpty) ...[
                    Text(
                      g.description!,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    
                    const SizedBox(height: 16),
                  ],

                  const Text('About', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _aboutColumn(
                          entries: [
                            _AboutEntry('Game', g.title),
                            _AboutEntry('Platform', g.platform ?? '-'),
                            _AboutEntry('Start', controller.formatTime(g.publishedDate)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _aboutColumn(
                          entries: [
                            _AboutEntry('End Date', controller.formatTime(g.endDate)),
                            _AboutEntry('Price', originalPrice.isNotEmpty ? 'FREE (was $originalPrice)' : 'FREE'),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: launchGiveaway,
                          child: const Text('Get It Now'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final text = g.openGiveawayUrl ?? '';
                          if (text.isEmpty) return;
                          await Clipboard.setData(ClipboardData(text: text));
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link disalin')));
                        },
                        icon: const Icon(Icons.share),
                        label: const Text('copy link'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  const Text('Screenshots', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: g.thumbnail != null
                        ? Image.network(g.thumbnail!, fit: BoxFit.cover)
                        : const Center(child: Icon(Icons.image_not_supported)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _aboutColumn({required List<_AboutEntry> entries}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: entries
          .map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _aboutRow(e.label, e.value),
              ))
          .toList(),
    );
  }

  Widget _aboutRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _AboutEntry {
  final String label;
  final String value;
  _AboutEntry(this.label, this.value);
}


