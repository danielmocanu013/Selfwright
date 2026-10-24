import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/device/device_settings.dart';

void main() {
  test('panel arrangement and the side divider survive saving', () {
    const settings = DeviceSettings(
      lastProfile: 'guest',
      planner: PlannerLayout(
        arrangement: PanelArrangement.sideBySide,
        sideDividerFraction: 0.4,
        dividerFraction: 0.5,
      ),
    );
    final restored = DeviceSettings.fromJson(
      jsonDecode(jsonEncode(settings.toJson())) as Map<String, dynamic>,
    );
    expect(restored, settings);
    expect(restored.planner.arrangement, PanelArrangement.sideBySide);
    expect(restored.planner.sideDividerFraction, 0.4);
    expect(restored.planner.dividerFraction, 0.5);
  });

  test('settings saved before panel layouts existed load as automatic', () {
    final restored = PlannerLayout.fromJson({'range': 'month'});
    expect(restored.arrangement, PanelArrangement.automatic);
    expect(restored.sideDividerFraction, 0.5);
    expect(
      PlannerLayout.fromJson({
        'arrangement': 'diagonal',
        'sideDividerFraction': 0.99,
      }),
      const PlannerLayout(sideDividerFraction: 0.75),
    );
  });
}
