import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';
import 'package:temutim/screens/lecturer_needs_page.dart';
import 'package:temutim/services/lecturer_activities.dart';
import 'lecturer_activity_test.dart' show MemoryActivities;
import 'lecturer_entry_test.dart' show lecturerUser;

void main(){
 testWidgets('Figma form starts at Detail and requires real title and description',(t)async{
  await (FontLoader('Manrope')..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  final c=LecturerActivities(uid:lecturerUser.uid,repository:MemoryActivities());
  await t.pumpWidget(MaterialApp(home:LecturerNeedsPage(preview: true,user:lecturerUser,activities:c,initialKind:ActivityKind.scientific)));
  expect(find.text('Detail kegiatan'),findsOneWidget);
  await t.tap(find.text('Lanjut'));await t.pumpAndSettle();
  expect(find.text('Isi judul kegiatan.'),findsOneWidget);expect(c.items,isEmpty);
  c.dispose();
 });
}
