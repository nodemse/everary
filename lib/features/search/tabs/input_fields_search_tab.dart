import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/userdata/input_field.dart';
import 'package:everary/features/notes/widgets/input_field_item_widget.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class InputFieldsSearchTab extends StatefulWidget {
  final SearchPageController model; // type générique, ton model avec fetchInputFields()

  const InputFieldsSearchTab({super.key, required this.model});

  @override
  _InputFieldsSearchTabState createState() => _InputFieldsSearchTabState();
}

class _InputFieldsSearchTabState extends State<InputFieldsSearchTab> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<InputField>>(
      future: widget.model.fetchInputFields(), // Future<List<Map<String, dynamic>>>
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return getLoadingWidget(Theme.of(context).primaryColor);
        } else if (snapshot.hasError) {
          return emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
        }

        final inputFields = snapshot.data!;
        final double contentPadding = AppDimensions.getContentPadding();


        return ListView.builder(
          // On passe la liste actuelle à la fonction de reorder pour éviter les décalages
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.all(contentPadding),
          itemCount: inputFields.length,
          itemBuilder: (context, index) {
            final inputField = inputFields[index];

            if (inputField.textTag.isEmpty) {
              return SizedBox.shrink(key: ValueKey('empty_$index'));
            }

            return Padding(
              // La clé doit être unique et persistante (le GUID est parfait)
              key: ValueKey('$inputField.textTag_${inputField.location.mepsDocumentId}'),
              padding: EdgeInsets.only(top: index == 0 ? 0 : 10),
              child: _KeepAliveInputFieldItem(
                inputField: inputField,
                onUpdated: () => setState(() {}),
                searchQuery: widget.model.query,
              ),
            );
          },
        );
      },
    );
  }
}

class _KeepAliveInputFieldItem extends StatefulWidget {
  final InputField inputField;
  final VoidCallback onUpdated;
  final String searchQuery;

  const _KeepAliveInputFieldItem({
    required this.inputField,
    required this.onUpdated,
    this.searchQuery = '',
  });

  @override
  State<_KeepAliveInputFieldItem> createState() => _KeepAliveInputFieldItemState();
}

class _KeepAliveInputFieldItemState extends State<_KeepAliveInputFieldItem>
    with AutomaticKeepAliveClientMixin {

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return InputFieldItemWidget(
      inputField: widget.inputField,
      onUpdated: widget.onUpdated,
      fullField: false,
      highlightQuery: widget.searchQuery,
    );
  }
}

