# SlicerROS2 Extension (SuperBuild)

3D Slicer extension wrapper repository for [slicer_ros2_module](https://github.com/rosmed/slicer_ros2_module), built against [minimal_ros2](https://github.com/rosmed/minimal_ros2) so it can be built, packaged, and distributed through the 3D Slicer Extensions Manager without a system-wide ROS 2 installation.

## What this SuperBuild builds

1. **`minimal_ros2`** — standalone C/C++/Python ROS 2 runtime (CycloneDDS, `rclcpp`, `rclpy`, `tf2_ros`, `urdf`, `kdl_parser`, `orocos_kdl`, and standard message/service interfaces).
2. **`assimp`** — static library used by `slicer_ros2_module` for URDF mesh loading.
3. **`slicer_ros2_module`** — 3D Slicer loadable module (`ROS2`), MRML/Logic Python wrappers, `slicerros2` Python helpers, and `ROS2Tests`.

## Building locally

### Full SuperBuild (fetches all sources from GitHub)

```bash
cmake -B build -S . \
  -DSlicer_DIR=/path/to/Slicer-SuperBuild/Slicer-build \
  -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
```

### Fast local iteration (reusing prebuilt dependencies and local module checkout)

```bash
cmake -B build -S . \
  -DSlicer_DIR=/path/to/Slicer-SuperBuild/Slicer-build \
  -DCMAKE_BUILD_TYPE=Release \
  -DMINIMAL_ROS_DIR=/path/to/minimal_ros2-install \
  -DASSIMP_DIR=/path/to/assimp-install \
  -Dslicer_ros2_module_SOURCE_DIR=/path/to/slicer_ros2_module
cmake --build build --parallel
```

### Packaging the Slicer Extension Archive

```bash
cmake --build build/inner-build --target package
```

This invokes `SlicerExtensionCPack` (including macOS `SlicerExtensionCPackBundleFixup`) and produces a `.tar.gz` (macOS/Linux) or `.zip` (Windows) archive in `build/inner-build/` ready for installation via **Extensions Manager → Install from file** or upload to the Slicer Extensions Server.

## ExtensionsIndex entry

See [`SlicerROS2.json`](SlicerROS2.json) for the catalog entry template to submit to [Slicer/ExtensionsIndex](https://github.com/Slicer/ExtensionsIndex).
