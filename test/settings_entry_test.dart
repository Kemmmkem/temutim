import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/student_area.dart';
import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, profileUser;
import 'student_home_test.dart' show completeProfile;

void main(){
  testWidgets('Profil Saya exposes the Figma account settings entry',(tester)async{
    await (FontLoader('Manrope')..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme:ThemeData(fontFamily:'Manrope'),home:StudentAreaPage(preview: true,user:profileUser,
      repository:MemoryProfiles()..value=completeProfile,drafts:MemoryDrafts())));
    await tester.pumpAndSettle();await tester.tap(find.byKey(const ValueKey('nav-Profil')));await tester.pumpAndSettle();
    expect(find.byTooltip('Pengaturan akun'),findsOneWidget);
  });
}
