import 'package:path/path.dart' as p;
import 'package:path/path.dart';
import 'package:process_run/shell.dart';
import 'package:process_run/shell_run.dart';
import 'package:process_run/stdio.dart';
import 'package:tekartik_app_node_build/app_build.dart';
import 'package:tekartik_app_node_build/gcf_build.dart';
import 'package:tekartik_common_utils/common_utils_import.dart';

import 'deploy_copy.dart';
import 'gcf_common.dart';

/// Compile bin/main.dart to deploy/functions/index.js
/// Builds the current package and starts the local Firebase emulator.
Future gcfNodeBuildAndServe({
  String directory = 'bin',
  String deployDirectory = 'deploy',
  String? projectId,
}) async {
  await gcfNodePackageBuildAndServe(
    '.',
    directory: directory,
    deployDirectory: deployDirectory,
    projectId: projectId,
  );
}

/// Builds a package and starts the local Firebase emulator.
Future gcfNodePackageBuildAndServe(
  String path, {
  String directory = 'bin',
  String deployDirectory = 'deploy',
  String? projectId,
  int? port,
}) async {
  await gcfNodePackageBuild(
    path,
    directory: directory,
    deployDirectory: deployDirectory,
  );
  await gcfNodePackageServe(
    path,
    directory: deployDirectory,
    projectId: projectId,
    port: port,
  );
}

/// Deprecated legacy GCF build entrypoint.
@Deprecated('Use gcfNodePackageBuild')
Future gcfNodeBuild({
  String directory = 'bin',
  String deployDirectory = 'deploy',
}) async {
  await gcfNodePackageBuild(
    '.',
    directory: directory,
    deployDirectory: deployDirectory,
  );
}

/// Compiles a package entrypoint and copies it to the functions deploy folder.
Future gcfNodePackageBuild(
  String path, {
  String directory = 'bin',
  String deployDirectory = 'deploy',

  /// Default to main.dart inside [directory]
  String? srcFile,
  bool? debug,
}) async {
  srcFile ??= 'main.dart';
  await nodePackageCompileJs(
    path,
    input: join(directory, srcFile),
    debug: debug,
  );

  await gcfNodePackageCopyToDeploy(
    path,
    directory: directory,
    deployDirectory: deployDirectory,
    jsSrcFile: '${basename(srcFile)}.js',
  );
}

/// Installs npm dependencies for the generated Firebase functions package.
Future gcfNodePackageNpmInstall(
  String path, {
  bool force = false,
  String deployDirectory = 'deploy',
}) async {
  //print('# ${File(join(path, deployDirectory, 'functions', 'package.json')).statSync()}');
  if ((File(
    join(path, deployDirectory, 'functions', 'package.json'),
  ).existsSync())) {
    if (force ||
        !(Directory(
          join(path, deployDirectory, 'functions', 'node_modules'),
        ).existsSync())) {
      await Shell(
        workingDirectory: join(path, deployDirectory, 'functions'),
      ).run('npm install');
    }
  }
}

/// The generated Firebase functions package path (`deploy/functions`).
String gcfNodePackageFunctionsPath(
  String path, {
  String deployDirectory = 'deploy',
}) => join(path, deployDirectory, 'functions');

/// Checks the npm dependencies of the generated Firebase functions package
/// against `package.json` and the optional [minConstraints]
/// (`{'firebase-admin': '^14.4.0'}`), see [nodePackageNpmCheck].
Future<NodePackageNpmCheckResult> gcfNodePackageNpmCheck(
  String path, {
  String deployDirectory = 'deploy',
  Map<String, String>? minConstraints,
  List<String>? requiredDependencies,
}) => nodePackageNpmCheck(
  gcfNodePackageFunctionsPath(path, deployDirectory: deployDirectory),
  minConstraints: minConstraints,
  requiredDependencies: requiredDependencies,
);

/// Checks the npm dependencies of the generated Firebase functions package
/// and runs `npm install` if the installed versions are not up to date with
/// `package.json` and the optional [minConstraints], see
/// [nodePackageNpmInstallIfNeeded].
Future<NodePackageNpmCheckResult> gcfNodePackageNpmInstallIfNeeded(
  String path, {
  String deployDirectory = 'deploy',
  Map<String, String>? minConstraints,
  List<String>? requiredDependencies,
  bool updatePackageJson = false,
  bool force = false,
  bool verbose = false,
}) => nodePackageNpmInstallIfNeeded(
  gcfNodePackageFunctionsPath(path, deployDirectory: deployDirectory),
  minConstraints: minConstraints,
  requiredDependencies: requiredDependencies,
  updatePackageJson: updatePackageJson,
  force: force,
  verbose: verbose,
);

/// Upgrades `firebase-functions` in the generated Firebase functions package.
Future gcfNodePackageNpmUpgrade(
  String path, {
  String deployDirectory = 'deploy',
}) async {
  //print('# ${File(join(path, deployDirectory, 'functions', 'package.json')).statSync()}');
  if ((File(
    join(path, deployDirectory, 'functions', 'package.json'),
  ).existsSync())) {
    await Shell(
      workingDirectory: join(path, deployDirectory, 'functions'),
    ).run('npm install --save firebase-functions@latest');
  }
}

/// Upgrades `firebase-admin` in the generated Firebase functions package.
Future gcfNodePackageNpmUpgradeFirebaseAdmin(
  String path, {
  String deployDirectory = 'deploy',
}) async {
  //print('# ${File(join(path, deployDirectory, 'functions', 'package.json')).statSync()}');
  if ((File(
    join(path, deployDirectory, 'functions', 'package.json'),
  ).existsSync())) {
    await Shell(
      workingDirectory: join(path, deployDirectory, 'functions'),
    ).run('npm install --save firebase-admin@latest');
  }
}

/// Serves the current package with the Firebase CLI.
Future gcfNodeServe({String directory = 'deploy', String? projectId}) async {
  await gcfNodePackageServe('.', directory: directory, projectId: projectId);
}

/// Serves a built package with the Firebase CLI.
Future gcfNodePackageServe(
  String path, {
  String directory = 'deploy',
  String? projectId,
  int? port,
}) async {
  await gcfNodePackageNpmInstall(path, deployDirectory: directory);
  var shell = Shell(workingDirectory: join(path, directory));
  await shell.run(
    'firebase serve${gcfNodePackageFirebaseArgProjectId(projectId)}'
    '${port == null ? '' : ' -p $port'}',
  );
}

/// Deploy functions.
///
/// [force] adds `--force` (see [gcfNodePackageDeployFunctionsCommand]).
Future<void> gcfNodePackageDeployFunctions(
  String path, {
  String deployDirectory = 'deploy',
  String? projectId,
  List<String>? functions,
  bool? force,
}) async {
  var shell = Shell(workingDirectory: join(path, deployDirectory));

  await shell.run(
    gcfNodePackageDeployFunctionsCommand(
      deployDirectory: deployDirectory,
      projectId: projectId,
      functions: functions,
      force: force,
    ),
  );
}

/// Serve functions: `firebase emulators:start --only functions[:name,...]`
/// in the deploy directory.
///
/// [port] is not used, see [gcfNodePackageServeFunctionsCommand].
Future<void> gcfNodePackageServeFunctions(
  String path, {
  String deployDirectory = 'deploy',
  String? projectId,
  List<String>? functions,
  int? port,
}) async {
  var shell = Shell(workingDirectory: join(path, deployDirectory));

  await shell.run(
    gcfNodePackageServeFunctionsCommand(
      deployDirectory: deployDirectory,
      projectId: projectId,
      functions: functions,
      port: port,
    ),
  );
}

/// Deprecated legacy serve entrypoint.
// Bad name and implementation - to delete 2021-04-19
@Deprecated('Misnamed since this actually serve')
Future gcfNodeCreate({String directory = 'deploy'}) async {
  var shell = Shell(workingDirectory: directory);
  await shell.run('firebase serve');
}

/// Convert main.dart to index.js
/// Copies the current package build output into the functions deploy folder.
Future gcfNodeCopyToDeploy({
  String directory = 'bin',
  String deployDirectory = 'deploy',
}) async {
  await gcfNodePackageCopyToDeploy(
    '.',
    directory: directory,
    deployDirectory: deployDirectory,
  );
}

/// Convert main.dart to index.js
/// Copies a package build output into the functions deploy folder.
Future gcfNodePackageCopyToDeploy(
  String path, {
  String directory = 'bin',
  String deployDirectory = 'deploy',
  String? jsSrcFile,
}) async {
  await copyCompiledJsToDeploy(
    join(path, 'build', directory, jsSrcFile ?? 'main.dart.js'),
    join(path, deployDirectory, 'functions', 'index.js'),
  );
}

/// Returns the default Firebase project id from the environment.
String getDefaultProjectId() {
  return ShellEnvironment().vars['TEKARTIK_FIREBASE_PROJECT_ID'] ??
      '-unset-project-id-';
}

/// New builder helper
class GcfNodeAppBuilder implements CommonAppBuilder {
  /// Optional generation target used by callers integrating with codegen.
  final String? target;

  /// Builder configuration.
  late final GcfNodeAppOptions options;

  /// Absolute path to the deploy directory.
  String get deployFullPath {
    if (p.isAbsolute(options.deployDir)) {
      return options.deployDir;
    } else {
      return join(options.packageTop, options.deployDir);
    }
  }

  /// Creates a builder with Google Cloud Function defaults.
  GcfNodeAppBuilder({GcfNodeAppOptions? options, this.target}) {
    this.options =
        options ?? GcfNodeAppOptions(projectId: getDefaultProjectId());
  }

  /// Builds the configured function package.
  Future<void> build() async {
    await generateVersionIfNeeded();
    await gcfNodePackageBuild(
      options.packageTop,
      directory: options.srcDir,
      deployDirectory: options.deployDir,
      srcFile: options.srcFile,
    );
  }

  /// Copies the compiled output (of [GcfNodeAppOptions.srcFile], default
  /// main.dart) to the deploy directory.
  Future<void> copyToDeploy() async {
    await gcfNodePackageCopyToDeploy(
      options.packageTop,
      directory: options.srcDir,
      deployDirectory: options.deployDir,
      jsSrcFile: '${basename(options.srcFile ?? 'main.dart')}.js',
    );
  }

  /// Serves only the configured functions with the Firebase emulator.
  Future<void> serveFunctions({List<String>? functions}) async {
    await gcfNodePackageServeFunctions(
      options.packageTop,
      deployDirectory: options.deployDir,
      projectId: options.projectId,
      port: options.port,
      functions: functions ?? options.functions,
    );
  }

  /// Serves the full deploy directory with the Firebase CLI.
  Future<void> serve() async {
    await gcfNodePackageServe(
      options.packageTop,
      directory: options.deployDir,
      projectId: options.projectId,
      port: options.port,
    );
  }

  /// Builds the package ([build]: the version file, then
  /// [GcfNodeAppOptions.srcFile]) and serves it ([serve], `firebase serve`).
  Future<void> buildAndServe() async {
    await build();
    await serve();
  }

  /// Builds the package and serves only the configured functions.
  Future<void> buildAndServeFunctions({List<String>? functions}) async {
    await build();

    await serveFunctions(functions: functions);
  }

  /// Removes generated build and deploy artifacts (build and
  /// `<deployDir>/functions/index.js`).
  Future<void> clean() async {
    await nodePackageClean(
      options.packageTop,
      deployDirectory: join(options.deployDir, 'functions'),
    );
  }

  /// Builds the package and deploys the configured functions.
  ///
  /// [force] adds `--force` to the deploy command (see
  /// [gcfNodePackageDeployFunctionsCommand]), [npmInstall] installs the npm
  /// dependencies first when needed (see [deployFunctions]).
  Future<void> buildAndDeployFunctions({
    List<String>? functions,
    bool? force,
    bool npmInstall = false,
  }) async {
    await build();

    await deployFunctions(
      functions: functions,
      force: force,
      npmInstall: npmInstall,
    );
  }

  /// Deploys the configured functions with the Firebase CLI.
  ///
  /// [force] adds `--force`: the functions no longer in the deploy folder are
  /// deleted and the runtime upgrade checks bypassed without confirmation.
  ///
  /// [npmInstall] first runs [npmInstallIfNeeded]: `npm install` in the
  /// functions folder when its dependencies are missing or not up to date
  /// with its `package.json`. Without them the Firebase CLI fails ("Couldn't
  /// find firebase-functions package"), as from a fresh clone, where
  /// `node_modules` is git ignored. Throws a [StateError] when they are still
  /// not up to date after it, nothing being deployed.
  Future<void> deployFunctions({
    List<String>? functions,
    bool? force,
    bool npmInstall = false,
  }) async {
    if (npmInstall) {
      var result = await npmInstallIfNeeded();
      if (!result.isOk) {
        throw StateError(
          'npm dependencies not up to date in '
          '${gcfNodePackageFunctionsPath(options.packageTop, deployDirectory: options.deployDir)}: '
          '$result',
        );
      }
    }
    await gcfNodePackageDeployFunctions(
      options.packageTop,
      projectId: options.projectId,
      deployDirectory: options.deployDir,
      functions: functions ?? options.functions,
      force: force,
    );
  }

  /// Installs npm dependencies for the generated functions package.
  Future<void> npmInstall() async {
    await gcfNodePackageNpmInstall(
      options.packageTop,
      deployDirectory: options.deployDir,
    );
  }

  /// Checks the npm dependencies of the generated functions package against
  /// `package.json` and the optional [minConstraints], nothing is installed.
  Future<NodePackageNpmCheckResult> npmCheck({
    Map<String, String>? minConstraints,
    List<String>? requiredDependencies,
  }) => gcfNodePackageNpmCheck(
    options.packageTop,
    deployDirectory: options.deployDir,
    minConstraints: minConstraints,
    requiredDependencies: requiredDependencies,
  );

  /// Checks the npm dependencies of the generated functions package and runs
  /// `npm install` if the installed versions are not up to date with
  /// `package.json` and the optional [minConstraints].
  Future<NodePackageNpmCheckResult> npmInstallIfNeeded({
    Map<String, String>? minConstraints,
    List<String>? requiredDependencies,
    bool updatePackageJson = false,
    bool force = false,
    bool verbose = false,
  }) => gcfNodePackageNpmInstallIfNeeded(
    options.packageTop,
    deployDirectory: options.deployDir,
    minConstraints: minConstraints,
    requiredDependencies: requiredDependencies,
    updatePackageJson: updatePackageJson,
    force: force,
    verbose: verbose,
  );

  /// Upgrades `firebase-functions` in the generated functions package.
  Future<void> npmUpgrade() async {
    await gcfNodePackageNpmUpgrade(
      options.packageTop,
      deployDirectory: options.deployDir,
    );
  }

  /// Upgrades `firebase-admin` in the generated functions package.
  Future<void> npmUpgradeFirebaseAdmin() async {
    await gcfNodePackageNpmUpgradeFirebaseAdmin(
      options.packageTop,
      deployDirectory: options.deployDir,
    );
  }

  @override
  /// Root package path for this builder.
  String get path => options.packageTop;
}
