part of '../song_playback_bar.dart';

// --- menu pod przytrzymaniem kafelka YouTube'a ---

/// Co można zrobić z filmem poza odtworzeniem go w pasku. Trzymane tu, a nie
/// pod osobną ikoną w rzędzie przycisków, bo dotyczy dokładnie tego kafelka.
enum _YoutubeAction {
  copyLink(MdiIcons.linkVariant, 'Kopiuj link'),
  open(MdiIcons.openInNew, 'Przejdź do nagrania');

  const _YoutubeAction(this.icon, this.text);

  final IconData icon;
  final String text;
}

Future<void> _showYoutubeOptions(BuildContext context, SongHeader song, Offset globalPosition) async {

  final String? link = song.youtubeUrl;
  if (link == null) return;

  final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

  final _YoutubeAction? action = await showMenu<_YoutubeAction>(
    context: context,
    position: RelativeRect.fromRect(globalPosition & Size.zero, Offset.zero & overlay.size),
    items: [
      for (final _YoutubeAction action in _YoutubeAction.values)
        PopupMenuItem<_YoutubeAction>(
          value: action,
          child: Row(
            children: [
              Icon(action.icon, size: 20),
              const SizedBox(width: 10),
              Text(action.text),
            ],
          ),
        ),
    ],
  );

  switch (action) {
    case _YoutubeAction.copyLink:
      await Clipboard.setData(ClipboardData(text: link));
      if (context.mounted) showAppToast(context, text: 'Skopiowano link.');
      break;

    case _YoutubeAction.open:
      launchURL(link);
      break;

    case null:
      break;
  }
}
