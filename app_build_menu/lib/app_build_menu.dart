/// `dev_build` console menus around the `tekartik_app_node_build` builders:
/// [nodeMenuAppContent] (a node app), [gcfMenuAppContent] and
/// [gcfMenuAppBuilderContent] (Firebase functions), [menuAppContent] (pub
/// items).
///
/// Re-exports `package:dev_build/menu/menu_io.dart` and the
/// `tekartik_app_node_build` libraries: one import for a `tool/` script.
library;

export 'package:dev_build/menu/menu_io.dart';
export 'package:tekartik_app_node_build/afc_build.dart';
export 'package:tekartik_app_node_build/app_build.dart';
export 'package:tekartik_app_node_build/gcf_build.dart';

export 'src/app_build_menu.dart'
    show
        menuAppContent,
        nodeMenuAppContent,
        gcfMenuAppContent,
        gcfMenuAppBuilderContent;
