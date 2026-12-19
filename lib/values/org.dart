import 'package:flutter/material.dart';

import 'org_base.dart';

export 'org_base.dart';

/// Kolory organizacji na ekran.
extension OrgColorsOf on Org{

  OrgColors get colors{
    switch(this){
      case Org.zhp: return OrgColors(
        colorMain: Colors.purple[900]!,
        colorAccent: Colors.red[900]!,
        colorDarkMain: Colors.purple,
        colorDarkAccent: Colors.red,
      );
      case Org.zhpZuch: return OrgColors(
        colorMain: Colors.orange[900]!,
        colorAccent: Colors.yellow[800]!,
        colorDarkMain: Colors.orange[700]!,
        colorDarkAccent: Colors.yellow[600]!,
      );
      case Org.zhr: return OrgColors(
        colorMain: Colors.lightGreen[700]!,
        colorAccent: Colors.teal[900]!,
        colorDarkMain: Colors.lightGreen,
        colorDarkAccent: Colors.teal[600]!,
      );
      case Org.zhrZuchChlop: return OrgColors(
        colorMain: Colors.red[900]!,
        colorAccent: Colors.orange[900]!,
        colorDarkMain: Colors.red,
        colorDarkAccent: Colors.orange,
      );
      case Org.zhrChlop: return OrgColors(
        colorMain: Colors.indigo[800]!,
        colorAccent: Colors.teal[400]!,
        colorDarkMain: Colors.indigo[600]!,
        colorDarkAccent: Colors.teal[400]!,
      );
      case Org.zhrZuchDziew: return OrgColors(
        colorMain: Colors.purple[900]!,
        colorAccent: Colors.pink[900]!,
        colorDarkMain: Colors.purple,
        colorDarkAccent: Colors.pink,
      );
      case Org.zhrDziew: return OrgColors(
        colorMain: Colors.purple[200]!,
        colorAccent: Colors.teal[400]!,
        colorDarkMain: Colors.purple[100]!,
        colorDarkAccent: Colors.teal[400]!,
      );
      case Org.fse: return OrgColors(
        colorMain: Colors.orange[800]!,
        colorAccent: Colors.yellow[800]!,
        colorDarkMain: Colors.orange,
        colorDarkAccent: Colors.yellow[600]!,
      );
      case Org.sh: return OrgColors(
        colorMain: Colors.blue,
        colorAccent: Colors.blue,
        colorDarkMain: Colors.blue,
        colorDarkAccent: Colors.blue,
      );
      case Org.zhpNL: return OrgColors(
        colorMain: Colors.teal,
        colorAccent: Colors.teal,
        colorDarkMain: Colors.teal,
        colorDarkAccent: Colors.teal,
      );
      case Org.hrp: return OrgColors(
        colorMain: Colors.red,
        colorAccent: Colors.red,
        colorDarkMain: Colors.red,
        colorDarkAccent: Colors.red,
      );
    }
  }

}

class OrgColors{

  static OrgColors outOfDate = OrgColors(
    colorMain: Colors.grey[800]!,
    colorAccent: Colors.grey[600]!,
    colorDarkMain: Colors.grey[200]!,
    colorDarkAccent: Colors.grey[400]!,
  );
  
  final Color colorMain;
  final Color colorAccent;
  final Color colorDarkMain;
  final Color colorDarkAccent;

  const OrgColors({
    required this.colorMain,
    required this.colorAccent,
    required this.colorDarkMain,
    required this.colorDarkAccent
  });

  Color avgColor(bool isDark){

    Color colorMain = main(isDark);
    Color colorAccent = accent(isDark);

    return Color.fromARGB(
      255,
      256*(colorMain.r + colorAccent.r)~/2,
      256*(colorMain.g + colorAccent.g)~/2,
      256*(colorMain.b + colorAccent.b)~/2
    );
  }

  Color main(bool isDark) => isDark?colorDarkMain:colorMain;
  Color accent(bool isDark) => isDark?colorDarkAccent:colorAccent;

  OrgColors copyWith({
    Color? colorMain,
    Color? colorAccent,
    Color? colorDarkMain,
    Color? colorDarkAccent
  }) => OrgColors(
    colorMain: colorMain??this.colorMain,
    colorAccent: colorAccent??this.colorAccent,
    colorDarkMain: colorDarkMain??this.colorDarkMain,
    colorDarkAccent: colorDarkAccent??this.colorDarkAccent
  );

}
