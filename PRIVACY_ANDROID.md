# DSH Go 安卓隐私版

## 2.3.2-privacy.1 候选版本

从上游 2.3.2 的 af72dd41cdfb04cf171a6bfc27803df6d30419fc 派生。main 和 baseline/upstream-2.3.2 保留上游，开发分支为 privacy/android-2.3.2。正式验证之前不发布稳定版标签。

| 提交 | 改动 |
| --- | --- |
| d528fbf | Android 内置引擎禁用额外日志、插件清单与 OpenTelemetry。依赖哈希变化会中止构建 |
| ef13749 | 关闭 Android 客户端统计、日活、匿名安装上报和应用更新，增加网络过滤与测试 |
| 6bc1149 | 应用 ID 增加 .privacy，独立签名，调整运行环境下载源 |
| 本次 | 适配 Flutter 3.50.4，采用 AGP 9.1.1、Gradle 9.3.1 和 test_api 0.7.14 |

### 数据边界

主 Dart isolate 的默认 HttpClient 拦截 chimneys.ai 及子域和 ccch1mneyyy.github.io。托管分享、论坛、插件市场等服务可能不可用。此过滤不覆盖 WebView、原生网络、外部浏览器、远程主机或用户工具。主动请求模型时仍会发送任务上下文，可能涉及文件、截图、屏幕文字和命令输出。请按需授权。切勿将用户密钥、签名目录、个人会话或未脱敏日志提交到仓库。

### ARM64 构建

使用 Linux x86_64、JDK 21、Flutter 3.50.4、Android SDK 36、Build Tools 36.0.0、NDK 28.2.13676358 和 Python 3。仅在首次创建个人签名时执行 bash tooling/privacy-key.sh。已有签名时直接使用原来的签名配置。保存完整签名目录的加密备份并限制读取权限。迁移后更新 signing.properties 中的绝对路径。

```bash
set -e
export DSH_MAVEN_MIRRORS=0
export DSH_PRIVACY_SIGNING="$HOME/.local/share/dsh-go-privacy/signing.properties"
test -s "$DSH_PRIVACY_SIGNING"
(cd app && flutter pub get)
dart tooling/privacy_network_test.dart
bash runtime/build-runtime.sh arm64-v8a
python3 -I tooling/check_runtime_bundle.py arm64
bash tooling/build-apk.sh --no-star --no-companion -- --no-pub
apk=app/build/app/outputs/flutter-apk/app-arm64-release.apk
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose --print-certs "$apk"
sha256sum "$apk"
```

核对签名证书 SHA-256 与签名目录中的 certificate.sha256。保留每次构建的提交、版本号、versionCode、APK 哈希和证书指纹。正式发布前检查安装、冷启动、DeepSeek API、本地文件、手机操控、重启及网络流量。测试时使用临时 API Key 和非敏感数据。

### 版本和回滚

下一次修改从隐私分支另开短期分支。递增 privacy.N，同步 app/pubspec.yaml 和 app/lib/state/app_info.dart。先验证上游变更，再合并。保留现有基线，避免强推。回滚代码可以在新分支上从已验证的提交重新构建，使用同一签名及更高 versionCode。直接安装旧 APK 可能被 Android 拒绝。原版和隐私版使用不同包名，数据互相隔离。卸载前先备份数据。
