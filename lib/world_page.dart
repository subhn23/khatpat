import 'package:flutter/widgets.dart';
import 'package:sutra_ui/sutra_ui.dart';

import 'brut.dart';
import 'palette.dart';
import 'store.dart';
import 'time.dart';
import 'type.dart';
import 'world.dart';

class WorldPage extends StatelessWidget {
  const WorldPage({
    super.key,
    required this.palette,
    required this.store,
    required this.now,
    required this.hour24,
    required this.onAdd,
  });

  final Palette palette;
  final Store store;
  final DateTime now;
  final bool hour24;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('World clock', style: monoTitle(p))),
            SuButton(
              label: 'Add city',
              icon: LucideIcons.plus,
              onPressed: onAdd,
            ),
          ],
        ),
        const SizedBox(height: SuSpace.s4),
        Expanded(
          child: store.cities.isEmpty
              ? Center(
                  child: Text(
                    'No cities yet. Add one to see its time.',
                    style: SuType.subtle(p.su),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, box) {
                    final columns = (box.maxWidth / 260).floor().clamp(1, 4);
                    final width =
                        (box.maxWidth - 6 - (columns - 1) * SuSpace.s4) /
                        columns;
                    return SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6, bottom: 6),
                        child: Wrap(
                          spacing: SuSpace.s4,
                          runSpacing: SuSpace.s4,
                          children: [
                            for (final c in store.cities)
                              SizedBox(width: width, child: _card(c)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _card(City city) {
    final p = palette;
    final there = timeIn(city, now);
    final (hh, half) = hours(there.time, hour24: hour24);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
      decoration: p.brut(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  city.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: monoTitle(p),
                ),
              ),
              SuIconButton(
                icon: LucideIcons.trash2,
                semanticLabel: 'Remove ${city.name}',
                onPressed: () => store.removeCity(city),
              ),
            ],
          ),
          Text(
            '$hh:${two(there.time.minute)}${half == null ? '' : ' $half'}',
            style: clockType(48, p.ink),
          ),
          const SizedBox(height: SuSpace.s2),
          Text('${there.day}, ${there.ahead}', style: SuType.subtle(p.su)),
        ],
      ),
    );
  }
}

/// The search window for adding a city.
class AddCity extends StatefulWidget {
  const AddCity({
    super.key,
    required this.palette,
    required this.store,
    required this.onClose,
  });

  final Palette palette;
  final Store store;
  final VoidCallback onClose;

  @override
  State<AddCity> createState() => _AddCityState();
}

class _AddCityState extends State<AddCity> {
  String _query = '';

  /// The field on top with the matches as chips under it, so that some show
  /// even above a keyboard on a phone held sideways.
  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final found = searchCities(_query);
    return TypingWindow(
      palette: p,
      onClose: widget.onClose,
      field: SuTextField(
        hint: 'City name',
        autofocus: true,
        onChanged: (v) => setState(() => _query = v),
      ),
      child: _query.trim().isEmpty
          ? null
          : SingleChildScrollView(
              padding: const EdgeInsets.only(
                top: SuSpace.s2,
                right: 2,
                bottom: 2,
              ),
              child: found.isEmpty
                  ? Text(
                      'No match. Try the largest city in that time zone.',
                      style: SuType.subtle(p.su),
                    )
                  : Wrap(
                      spacing: SuSpace.s2,
                      runSpacing: SuSpace.s2,
                      children: [
                        for (final c in found)
                          BrutChip(
                            palette: p,
                            label: c.name,
                            onTap: () {
                              widget.store.addCity(c);
                              widget.onClose();
                            },
                          ),
                      ],
                    ),
            ),
    );
  }
}
