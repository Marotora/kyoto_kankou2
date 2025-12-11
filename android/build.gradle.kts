// android/build.gradle.kts の内容を以下に統合

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// ビルドディレクトリの再定義（変更なし）
val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

// ★★★ すべての subprojects ロジックをこの単一ブロックに統合 ★★★
subprojects {
    // 1. ビルドディレクトリの再定義（サブプロジェクト）
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // 2. Kotlin バージョンの上書き (すべてのサブプロジェクトの依存関係に対して強制)
    project.configurations.all {
        resolutionStrategy.eachDependency {
            if (requested.group == "org.jetbrains.kotlin") {
                // ar_flutter_plugin の依存関係を 1.9.0 に強制変更
                useVersion("1.9.0") 
            }
        }
    }

    // 3. ar_flutter_plugin の namespace 修正 (特定のサブプロジェクトに対してのみ)
    if (project.name == "ar_flutter_plugin") {
        project.afterEvaluate {
            if (project.plugins.hasPlugin("com.android.library")) {
                (project.extensions.findByName("android") as? com.android.build.gradle.LibraryExtension)?.apply {
                    namespace = "com.example.arflutterplugin"
                }
            }
        }
    }
    
    // 4. アプリケーション依存性評価の順序付け
    if (project.name != "app") {
        project.evaluationDependsOn(":app")
    }
}
// ★★★ ここまで ★★★

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}