import 'package:dev_build/build_support.dart';
import 'package:dev_build/menu/menu_io.dart';
import 'package:dev_build/package.dart';
import 'package:dev_build/shell.dart';
import 'package:path/path.dart';
import 'package:tekartik_app_node_build/app_build.dart';
import 'package:tekartik_app_node_build/gcf_build.dart';

Future main(List<String> arguments) async {
  mainMenuConsole(arguments, menuAppContent);
}

/// Declares one `target ...` menu per builder of [builders] (labelled with
/// its `target`, else `<projectId> - <srcDir>`), each holding
/// [gcfMenuAppBuilderContent]; without [builders], the items of a single
/// `GcfNodeAppBuilder(options: options)` inline.
void gcfMenuAppContent({
  List<GcfNodeAppBuilder>? builders,
  GcfNodeAppOptions? options,
}) {
  if (builders != null) {
    for (var builder in builders) {
      menu(
        'target ${builder.target ?? '${builder.options.projectId} - ${basename(builder.options.srcDir)}'}',
        () {
          gcfMenuAppBuilderContent(builder: builder);
        },
      );
    }
  } else {
    var builder = GcfNodeAppBuilder(options: options);

    gcfMenuAppBuilderContent(builder: builder);
  }
}

/// Declares the items of the functions [builder]: an `npm` menu (install,
/// upgrade firebase-functions / firebase-admin) and a `gcf_build` menu
/// (build, serve, serveFunctions, clean, build & serve, deploy, a `setup
/// once` artifacts cleanup policy).
void gcfMenuAppBuilderContent({required GcfNodeAppBuilder builder}) {
  menu('npm', () {
    item('npm install', () async {
      await builder.npmInstall();
    });

    item('npm upgrade firebase-functions', () async {
      await builder.npmUpgrade();
    });

    item('npm upgrade firebase-admin', () async {
      await builder.npmUpgradeFirebaseAdmin();
    });
  });

  menu('gcf_build', () {
    item('build', () async {
      await builder.build();
    });

    item('serve', () async {
      await builder.serve();
    });

    item('serveFunctions', () async {
      await builder.serveFunctions();
    });

    item('clean', () async {
      await builder.clean();
    });

    item('build & serve', () async {
      await builder.buildAndServe();
    });

    item('build & serve functions', () async {
      await builder.buildAndServeFunctions();
    });

    item('deployFunctions', () async {
      await builder.deployFunctions(npmInstall: true);
    });

    item('build and deploy functions', () async {
      await builder.buildAndDeployFunctions(npmInstall: true);
    });

    menu('setup once', () {
      item('set 7 days artifacts deletion', () async {
        var shell = Shell(workingDirectory: builder.deployFullPath);
        await shell.run(
          'firebase --project ${builder.options.projectId} functions:artifacts:setpolicy --days 7'
          '${builder.options.region != null ? ' --location ${builder.options.region}' : ''}',
        );
      });
    });
  });
}

/// Declares a `node_build` menu around a [NodeAppBuilder] of [options]:
/// `build`, `run`, `clean` and `build & run`.
///
/// `build` and `build & run` are the legacy build_runner build of
/// [NodeAppOptions.srcDir] (a `build.yaml` needed) and always deploy
/// `main.dart` as `deploy/index.js`, [NodeAppOptions.srcFile] ignored; `run`
/// copies and runs `deploy/<srcFile>.js`.
void nodeMenuAppContent({required NodeAppOptions options}) {
  var builder = NodeAppBuilder(options: options);

  menu('node_build', () {
    item('build', () async {
      await builder.build();
    });

    item('run', () async {
      await builder.run();
    });

    item('clean', () async {
      await builder.clean();
    });

    item('build & run', () async {
      await builder.buildAndRun();
    });
  });
}

/// Declares a `pub` menu for the package at [path]: list sub projects,
/// `run_ci`, `run_ci (node)`, `pub_get` and `pub_upgrade` (what the `nbm`
/// command shows).
void menuAppContent({String path = '.'}) {
  Map pubspec;
  var checkPubspec = () async {
    try {
      pubspec = await pathGetPubspecYamlMap(path);
      return pubspec;
    } catch (_) {}
    return <String, Object?>{};
  }();

  menu('pub', () async {
    enter(() async {
      write('App path: ${absolute(path)}');
      var pubspec = await checkPubspec;

      write('Package: ${pubspec['name']}');
    });

    item('list sub projects', () async {
      await recursivePackagesRun(
        [path],
        action: (path) {
          write('project: ${absolute(path)}');
        },
      );
    });

    item('run_ci', () async {
      await packageRunCi(path);
    });

    item('run_ci (node)', () async {
      await nodePackageRunCi(path);
    });

    item('pub_get', () async {
      await packageRunCi(path, options: PackageRunCiOptions(pubGetOnly: true));
    });

    item('pub_upgrade', () async {
      await packageRunCi(
        path,
        options: PackageRunCiOptions(pubUpgradeOnly: true),
      );
    });
  });
}
