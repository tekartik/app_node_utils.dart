/// Building Dart code compiled to Node.js, from `tool/` scripts (Dart VM):
/// [NodeAppBuilder] compiles an entry point with dart2js, copies it to a
/// deploy folder and runs it with `node`; the `nodePackage*` functions do the
/// same on any package path, `nodePackageRunCi` runs the CI of a node package
/// and `nodePackageNpmCheck` checks its npm dependencies.
///
/// Firebase functions are in `gcf_build.dart`, Aliyun Function Compute in
/// `afc_build.dart`.
library;

export 'package:tekartik_build_node/build_node.dart'
    show
        nodePackageBuild,
        nodePackageCheck,
        nodePackageRunTest,
        nodePackageCompileJs;
export 'package:tekartik_build_node/package.dart'
    show nodePackageRunCi, NodePackageRunCiOptions;

export 'src/build.dart'
    show
        nodePackagePathNpmInstall,
        nodePackageRun,
        nodePackageCopyToDeploy,
        nodePackageClean,
        NodeAppBuilder;
export 'src/build_common.dart' show NodeAppOptions;
export 'src/copy_to_deploy.dart' show nodeCopyToDeploy;
export 'src/npm_check.dart'
    show
        NodePackageNpmCheckResult,
        NodePackageNpmDependencyCheck,
        nodePackageNpmCheck,
        nodePackageNpmInstallIfNeeded;
export 'src/run.dart' show nodeBuild, nodeRun, nodeBuildAndRun, nodeRunTest;
export 'src/run_options.dart' show NodeAppRunOptions;
