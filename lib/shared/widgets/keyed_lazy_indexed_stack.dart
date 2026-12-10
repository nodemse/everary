import 'package:material_ui/material_ui.dart';

/// IndexedStack paresseux : un onglet n'est construit qu'à sa première visite,
/// puis conservé en vie. Chaque onglet a son propre RepaintBoundary.
/// (Remplace FadeIndexedStack : le fade forçait un saveLayer sur tout l'arbre.)
class KeyedLazyIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const KeyedLazyIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  @override
  State<KeyedLazyIndexedStack> createState() => _KeyedLazyIndexedStackState();
}

class _KeyedLazyIndexedStackState extends State<KeyedLazyIndexedStack> {
  // Suivi par clé (ValueKey de l'onglet) : si un onglet disparaît ou apparaît,
  // les autres gardent leur état au lieu d'être reconstruits à cause d'un décalage de position.
  final Set<Object> _visited = <Object>{};

  Object _idOf(int i) => widget.children[i].key ?? i;

  @override
  Widget build(BuildContext context) {
    _visited.add(_idOf(widget.index));

    return IndexedStack(
      index: widget.index,
      children: [
        for (int i = 0; i < widget.children.length; i++)
          _visited.contains(_idOf(i))
              ? RepaintBoundary(key: widget.children[i].key, child: widget.children[i])
              : SizedBox.shrink(key: widget.children[i].key),
      ],
    );
  }
}
