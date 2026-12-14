import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

class ListRefresh extends ChangeNotifier {
  void bump() => notifyListeners();
}

void bumpLists(BuildContext context) {
  context.read<ListRefresh>().bump();
}

class ListRefreshBinding {
  ListRefreshBinding(BuildContext context, this.onRefresh) {
    _refresh = context.read<ListRefresh>()..addListener(onRefresh);
  }

  late final ListRefresh _refresh;
  final VoidCallback onRefresh;

  void dispose() => _refresh.removeListener(onRefresh);
}
