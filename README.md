# SST

系统界面精简：桌面、锁屏、截图、相机、无线、设置与后台清理。

仅测试iOS16/17.0，其它自测

## 编译

Mac 上 Xcode、Theos、ldid（`brew install ldid`）。

    make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless

roothide：

    make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
