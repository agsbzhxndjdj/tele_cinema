import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';
import 'power.dart';
import 'ui.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  static bool _unfinished(Movie m) {
    final p = Store.getPosition(m.id), d = StorageInfo.durSec(m.duration);
    return p > 0 && (d == 0 || p < d * 0.95);
  }

  static void _open(BuildContext context, Movie m) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => MovieDetailsScreen(m: m)));

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Store.tick,
        builder: (context, _, __) {
          final channel = Store.getString('libChannel');
          final sort = Store.getString('libSort', 'new');
          final channels = Store.channels();
          var all = Store.all();
          if (channels.any((c) => c.username == channel)) all = all.where((m) => m.channel == channel).toList();
          if (sort == 'name') all.sort((a, b) => a.title.compareTo(b.title));
          if (sort == 'year') all.sort((a, b) => b.year.compareTo(a.year));
          final history = Store.history();
          final watched = history.map((m) => m.id).toSet();
          final ratings = Store.ratings();
          final week = DateTime.now().subtract(const Duration(days: 7)).millisecondsSinceEpoch;
          final unseen = all.where((m) => !watched.contains(m.id)).toList();
          final lists = <String, List<Movie>>{
            'أكمل المشاهدة': history.where(_unfinished).toList(),
            'ما شفته': unseen,
            'جديد الأسبوع': all.where((m) => m.date >= week).toList(),
            'للنت الضعيف': all.where((m) => m.sizeMb > 0).toList()..sort((a, b) => a.sizeMb.compareTo(b.sizeMb)),
            'أعلى تقييمي': all.where((m) => (ratings[m.id] ?? 0) >= 4).toList()
              ..sort((a, b) => ratings[b.id]!.compareTo(ratings[a.id]!)),
          };
          return DefaultTabController(
            length: lists.length,
            child: Scaffold(
              appBar: AppBar(
                title: const Text('مكتبتي الذكية'),
                actions: [
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.sort),
                    tooltip: 'ترتيب',
                    onSelected: (v) => Store.setString('libSort', v),
                    itemBuilder: (_) => [
                      for (final e in const {'new': 'الأحدث', 'name': 'الاسم', 'year': 'سنة الإنتاج'}.entries)
                        CheckedPopupMenuItem(value: e.key, checked: sort == e.key, child: Text(e.value)),
                    ],
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.filter_list),
                    tooltip: 'القناة',
                    onSelected: (v) => Store.setString('libChannel', v),
                    itemBuilder: (_) => [
                      CheckedPopupMenuItem(value: '', checked: channel.isEmpty, child: const Text('كل القنوات')),
                      for (final c in channels)
                        CheckedPopupMenuItem(value: c.username, checked: channel == c.username, child: Text(c.title.isEmpty ? c.username : c.title)),
                    ],
                  ),
                ],
                bottom: TabBar(isScrollable: true, tabs: [
                  for (final e in lists.entries) Tab(text: '${e.key} (${e.value.length})'),
                ]),
              ),
              floatingActionButton: unseen.isEmpty
                  ? null
                  : FloatingActionButton.extended(
                      icon: const Icon(Icons.casino),
                      label: const Text('اختر لي فيلم'),
                      onPressed: () => _open(context, unseen[Random().nextInt(unseen.length)]),
                    ),
              body: TabBarView(children: [
                for (final list in lists.values)
                  list.isEmpty
                      ? const Center(child: Text('ما فيه أفلام هنا'))
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 90),
                          itemCount: list.length,
                          itemBuilder: (context, i) {
                            final m = list[i];
                            return ListTile(
                              leading: const Icon(Icons.movie_outlined),
                              title: Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                              subtitle: Text([m.quality, m.size, m.duration].where((x) => x.isNotEmpty).join(' • ')),
                              onTap: () => _open(context, m),
                              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                IconButton(
                                  tooltip: 'المفضلة',
                                  icon: Icon(Store.isFav(m.id) ? Icons.favorite : Icons.favorite_border),
                                  onPressed: () => Store.toggleFav(m),
                                ),
                                IconButton(
                                  tooltip: 'شاهد لاحقاً',
                                  icon: Icon(Store.isLater(m.id) ? Icons.watch_later : Icons.watch_later_outlined),
                                  onPressed: () => Store.toggleLater(m),
                                ),
                              ]),
                            );
                          },
                        ),
              ]),
            ),
          );
        },
      );
}
