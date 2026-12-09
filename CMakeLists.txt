cmake_minimum_required(VERSION 3.25...3.31 FATAL_ERROR)

project(SlicerROS2)

set(EXTENSION_NAME "${PROJECT_NAME}")

#-----------------------------------------------------------------------------
# Extension meta-information
#-----------------------------------------------------------------------------
set(EXTENSION_HOMEPAGE "https://slicer-ros2.readthedocs.io/")
set(EXTENSION_CATEGORY "Robotics")
set(EXTENSION_CONTRIBUTORS "Anton Deguet (Johns Hopkins University), Laura Connolly (Queen's University), SlicerROS2 contributors")
set(EXTENSION_DESCRIPTION "3D Slicer extension providing ROS 2 connectivity, TF2 transforms, robot URDF visualization, and robotics data exchange using minimal_ros2.")
set(EXTENSION_ICONURL "https://raw.githubusercontent.com/rosmed/SlicerROS2/main/SlicerROS2.png")
set(EXTENSION_SCREENSHOTURLS "https://raw.githubusercontent.com/rosmed/slicer_ros2_module/main/docs/images/dvrk-patient-cart-slicer.png")
set(EXTENSION_DEPENDS "NA")
set(EXTENSION_BUILD_SUBDIRECTORY inner-build)
set(EXTENSION_README_FILE "${CMAKE_CURRENT_SOURCE_DIR}/README.md")
set(EXTENSION_LICENSE_FILE "${CMAKE_CURRENT_SOURCE_DIR}/LICENSE")

set(SUPERBUILD_TOPLEVEL_PROJECT inner)

#-----------------------------------------------------------------------------
# SuperBuild option & build-tree launcher settings (must be set before UseSlicer)
#-----------------------------------------------------------------------------
option(${EXTENSION_NAME}_SUPERBUILD "Build ${EXTENSION_NAME} and the projects it depends on." ON)
mark_as_advanced(${EXTENSION_NAME}_SUPERBUILD)

if(NOT ${EXTENSION_NAME}_SUPERBUILD)
  set(MINIMAL_ROS_DIR "" CACHE PATH "Path to minimal_ros2 install prefix")
  set(MINIMAL_ROS_VENV_DIR "" CACHE PATH "Path to minimal_ros2 Python venv (optional)")

  if(MINIMAL_ROS_DIR AND EXISTS "${MINIMAL_ROS_DIR}")
    set(_SlicerROS2_MROS_LIB_PATHS)
    foreach(_lib_sub IN ITEMS lib lib64)
      if(IS_DIRECTORY "${MINIMAL_ROS_DIR}/${_lib_sub}")
        list(APPEND _SlicerROS2_MROS_LIB_PATHS "${MINIMAL_ROS_DIR}/${_lib_sub}")
      endif()
    endforeach()
    file(GLOB _vendor_lib_dirs
      "${MINIMAL_ROS_DIR}/opt/*/lib"
      "${MINIMAL_ROS_DIR}/opt/*/lib64"
    )
    foreach(_vdir IN LISTS _vendor_lib_dirs)
      if(IS_DIRECTORY "${_vdir}")
        list(APPEND _SlicerROS2_MROS_LIB_PATHS "${_vdir}")
      endif()
    endforeach()
    if(WIN32)
      list(APPEND _SlicerROS2_MROS_LIB_PATHS "${MINIMAL_ROS_DIR}/bin")
      # Vendor DLLs (console_bridge_vendor, spdlog_vendor, ...) are in opt/*/bin on Windows
      file(GLOB _vendor_bin_dirs "${MINIMAL_ROS_DIR}/opt/*/bin")
      foreach(_vbdir IN LISTS _vendor_bin_dirs)
        if(IS_DIRECTORY "${_vbdir}")
          list(APPEND _SlicerROS2_MROS_LIB_PATHS "${_vbdir}")
        endif()
      endforeach()
    endif()
    list(APPEND ${SUPERBUILD_TOPLEVEL_PROJECT}_EP_LABEL_LIBRARY_PATHS_LAUNCHER_BUILD
      _SlicerROS2_MROS_LIB_PATHS)

    set(_SlicerROS2_MROS_PY_PATHS)
    file(GLOB _mros_sp_dirs
      "${MINIMAL_ROS_DIR}/lib/python*/site-packages"
      "${MINIMAL_ROS_DIR}/lib64/python*/site-packages"
      "${MINIMAL_ROS_DIR}/Lib/site-packages"
      "${MINIMAL_ROS_VENV_DIR}/lib/python*/site-packages"
      "${MINIMAL_ROS_VENV_DIR}/lib64/python*/site-packages"
      "${MINIMAL_ROS_VENV_DIR}/Lib/site-packages"
    )
    foreach(_sp IN LISTS _mros_sp_dirs)
      if(IS_DIRECTORY "${_sp}")
        list(APPEND _SlicerROS2_MROS_PY_PATHS "${_sp}")
      endif()
    endforeach()
    if(_SlicerROS2_MROS_PY_PATHS)
      list(APPEND ${SUPERBUILD_TOPLEVEL_PROJECT}_EP_LABEL_PYTHONPATH_LAUNCHER_BUILD
        _SlicerROS2_MROS_PY_PATHS)
    endif()

    set(_SlicerROS2_MROS_ENVVARS "AMENT_PREFIX_PATH=${MINIMAL_ROS_DIR}")
    list(APPEND ${SUPERBUILD_TOPLEVEL_PROJECT}_EP_LABEL_ENVVARS_LAUNCHER_BUILD
      _SlicerROS2_MROS_ENVVARS)
    list(APPEND EXTENSION_ENVVARS_BUILD "${_SlicerROS2_MROS_ENVVARS}")
  endif()
endif()

#-----------------------------------------------------------------------------
# Extension dependencies
#-----------------------------------------------------------------------------
find_package(Slicer REQUIRED)
include(${Slicer_USE_FILE})
mark_as_superbuild(Slicer_DIR)

find_package(Git REQUIRED)
mark_as_superbuild(GIT_EXECUTABLE)

#-----------------------------------------------------------------------------
# Testing
#-----------------------------------------------------------------------------
# Disabled by default, as no ROS 2 installation is available on the Slicer
# extension build machines. Tests that only need the bundled minimal_ros2
# libraries are always enabled (if BUILD_TESTING is ON).
option(SlicerROS2_ENABLE_TESTS_REQUIRING_ROS_INSTALL
  "Enable tests that require a ROS 2 installation (not just the bundled minimal_ros2 libraries)"
  OFF
  )
mark_as_superbuild(SlicerROS2_ENABLE_TESTS_REQUIRING_ROS_INSTALL)

#-----------------------------------------------------------------------------
# SuperBuild setup
#-----------------------------------------------------------------------------
if(${EXTENSION_NAME}_SUPERBUILD)
  include("${CMAKE_CURRENT_SOURCE_DIR}/SuperBuild.cmake")
  return()
endif()

#-----------------------------------------------------------------------------
# Inner build: configure and build slicer_ros2_module as a Slicer extension
#-----------------------------------------------------------------------------
set(MINIMAL_ROS_DIR "" CACHE PATH "Path to minimal_ros2 install prefix")
set(MINIMAL_ROS_VENV_DIR "" CACHE PATH "Path to minimal_ros2 Python venv (optional)")
set(ASSIMP_DIR "" CACHE PATH "Path to assimp install prefix")
set(slicer_ros2_module_SOURCE_DIR "" CACHE PATH "Path to slicer_ros2_module source directory")

if(NOT MINIMAL_ROS_DIR OR NOT EXISTS "${MINIMAL_ROS_DIR}")
  message(FATAL_ERROR "MINIMAL_ROS_DIR [${MINIMAL_ROS_DIR}] must point to an existing minimal_ros2 install prefix.")
endif()
if(NOT slicer_ros2_module_SOURCE_DIR OR NOT EXISTS "${slicer_ros2_module_SOURCE_DIR}/CMakeLists.txt")
  message(FATAL_ERROR "slicer_ros2_module_SOURCE_DIR [${slicer_ros2_module_SOURCE_DIR}] must point to slicer_ros2_module source.")
endif()

set(SlicerROS2_USE_MINIMAL_ROS ON CACHE BOOL "Build against minimal_ros2" FORCE)
set(SlicerROS2_BUILD_SLICER_EXTENSION ON CACHE BOOL "Build as a 3D Slicer Extension" FORCE)

# Make Slicer's Python interpreter available to ROS2_to_vtkObjects.py codegen
if(NOT DEFINED ROS_Python3_EXECUTABLE)
  if(DEFINED PYTHON_EXECUTABLE AND EXISTS "${PYTHON_EXECUTABLE}")
    set(ROS_Python3_EXECUTABLE "${PYTHON_EXECUTABLE}" CACHE INTERNAL "Python interpreter for ROS 2")
  elseif(DEFINED Python3_EXECUTABLE AND EXISTS "${Python3_EXECUTABLE}")
    set(ROS_Python3_EXECUTABLE "${Python3_EXECUTABLE}" CACHE INTERNAL "Python interpreter for ROS 2")
  endif()
endif()

# Build slicer_ros2_module in-tree so its loadable/scripted targets register
# directly with SlicerExtensionGenerateConfig and SlicerExtensionCPack.
add_subdirectory("${slicer_ros2_module_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/ROS2")

#-----------------------------------------------------------------------------
# Install minimal_ros2 runtime libraries, ament_index, and Python packages
#-----------------------------------------------------------------------------
set(_ext_install_root "${Slicer_INSTALL_ROOT}${Slicer_BUNDLE_EXTENSIONS_LOCATION}")
set(_ext_site_packages_install_dir "${_ext_install_root}${PYTHON_SITE_PACKAGES_SUBDIR}")
set(_ext_share_install_dir "${_ext_install_root}share")

# 1. Core minimal_ros2 shared libraries -> Slicer_INSTALL_THIRDPARTY_LIB_DIR
if(APPLE)
  set(_shlib_patterns PATTERN "*.dylib" PATTERN "*.dylib.*")
elseif(WIN32)
  set(_shlib_patterns PATTERN "*.dll")
else()
  set(_shlib_patterns PATTERN "*.so" PATTERN "*.so.*")
endif()

foreach(_lib_sub IN ITEMS lib lib64)
  if(EXISTS "${MINIMAL_ROS_DIR}/${_lib_sub}")
    install(
      DIRECTORY "${MINIMAL_ROS_DIR}/${_lib_sub}/"
      DESTINATION "${Slicer_INSTALL_THIRDPARTY_LIB_DIR}"
      COMPONENT RuntimeLibraries
      FILES_MATCHING ${_shlib_patterns}
      PATTERN "python*" EXCLUDE
      PATTERN "cmake" EXCLUDE
      PATTERN "pkgconfig" EXCLUDE
      PATTERN "urdfdom*" EXCLUDE
    )
  endif()
endforeach()

if(WIN32 AND EXISTS "${MINIMAL_ROS_DIR}/bin")
  install(
    DIRECTORY "${MINIMAL_ROS_DIR}/bin/"
    DESTINATION "${Slicer_INSTALL_THIRDPARTY_BIN_DIR}"
    COMPONENT RuntimeLibraries
    FILES_MATCHING PATTERN "*.dll"
  )
endif()

# 2. Vendor shared libraries (console_bridge_vendor, spdlog_vendor, libyaml_vendor, ...)
foreach(_vdir IN LISTS _vendor_lib_dirs)
  if(IS_DIRECTORY "${_vdir}")
    install(
      DIRECTORY "${_vdir}/"
      DESTINATION "${Slicer_INSTALL_THIRDPARTY_LIB_DIR}"
      COMPONENT RuntimeLibraries
      FILES_MATCHING ${_shlib_patterns}
      PATTERN "cmake" EXCLUDE
      PATTERN "pkgconfig" EXCLUDE
      PATTERN "console_bridge" EXCLUDE
    )
  endif()
endforeach()
if(WIN32)
  file(GLOB _vendor_bin_dirs "${MINIMAL_ROS_DIR}/opt/*/bin")
  foreach(_vbdir IN LISTS _vendor_bin_dirs)
    if(IS_DIRECTORY "${_vbdir}")
      install(
        DIRECTORY "${_vbdir}/"
        DESTINATION "${Slicer_INSTALL_THIRDPARTY_BIN_DIR}"
        COMPONENT RuntimeLibraries
        FILES_MATCHING PATTERN "*.dll"
      )
    endif()
  endforeach()
endif()

# 3. ament_index resource index (resolved dynamically at runtime by vtkMRMLROS2Utils)
if(EXISTS "${MINIMAL_ROS_DIR}/share/ament_index")
  install(
    DIRECTORY "${MINIMAL_ROS_DIR}/share/ament_index"
    DESTINATION "${_ext_share_install_dir}"
    COMPONENT RuntimeLibraries
  )

  # 3b. pluginlib XML descriptors (e.g. share/urdf/urdf_parser_description.xml)
  # and plugin shared libraries searched under <prefix>/lib or <prefix>/bin.
  file(GLOB _pluginlib_index_files
    "${MINIMAL_ROS_DIR}/share/ament_index/resource_index/*__pluginlib__plugin/*"
  )
  foreach(_idx_file IN LISTS _pluginlib_index_files)
    if(NOT IS_DIRECTORY "${_idx_file}")
      file(STRINGS "${_idx_file}" _xml_rel_paths)
      foreach(_xml_rel IN LISTS _xml_rel_paths)
        if(_xml_rel AND EXISTS "${MINIMAL_ROS_DIR}/${_xml_rel}")
          get_filename_component(_xml_dir "${_xml_rel}" DIRECTORY)
          install(
            FILES "${MINIMAL_ROS_DIR}/${_xml_rel}"
            DESTINATION "${_ext_install_root}${_xml_dir}"
            COMPONENT RuntimeLibraries
          )
          if(EXISTS "${MINIMAL_ROS_DIR}/${_xml_dir}/package.xml")
            install(
              FILES "${MINIMAL_ROS_DIR}/${_xml_dir}/package.xml"
              DESTINATION "${_ext_install_root}${_xml_dir}"
              COMPONENT RuntimeLibraries
            )
          endif()
        endif()
      endforeach()
    endif()
  endforeach()

  # pluginlib searches <prefix>/lib (Unix) and <prefix>/bin (Windows) directly,
  # not Slicer's lib/Slicer-X.Y subdirectory.
  file(GLOB _urdf_plugin_libs
    "${MINIMAL_ROS_DIR}/lib/liburdf_xml_parser.so*"
    "${MINIMAL_ROS_DIR}/lib64/liburdf_xml_parser.so*"
    "${MINIMAL_ROS_DIR}/lib/liburdf_xml_parser*.dylib"
    "${MINIMAL_ROS_DIR}/bin/urdf_xml_parser.dll"
  )
  if(_urdf_plugin_libs)
    if(WIN32)
      set(_plugin_lib_dest "${_ext_install_root}bin")
    else()
      set(_plugin_lib_dest "${_ext_install_root}lib")
    endif()
    install(
      FILES ${_urdf_plugin_libs}
      DESTINATION "${_plugin_lib_dest}"
      COMPONENT RuntimeLibraries
    )
  endif()
endif()

# 4. ROS 2 Python packages (rclpy, rosidl_runtime_py, message/service bindings)
file(GLOB _mros_site_packages
  "${MINIMAL_ROS_DIR}/lib/python*/site-packages"
  "${MINIMAL_ROS_DIR}/lib64/python*/site-packages"
  "${MINIMAL_ROS_DIR}/Lib/site-packages"
)
foreach(_sp IN LISTS _mros_site_packages)
  if(IS_DIRECTORY "${_sp}")
    install(
      DIRECTORY "${_sp}/"
      DESTINATION "${_ext_site_packages_install_dir}"
      COMPONENT RuntimeLibraries
      PATTERN "__pycache__" EXCLUDE
      PATTERN "*.pyc" EXCLUDE
    )
  endif()
endforeach()

# 5. Pure-Python runtime dependencies from minimal_ros2 venv (needed by rclpy / messages)
if(MINIMAL_ROS_VENV_DIR)
  file(GLOB _venv_site_packages
    "${MINIMAL_ROS_VENV_DIR}/lib/python*/site-packages"
    "${MINIMAL_ROS_VENV_DIR}/Lib/site-packages"
  )
  set(_runtime_venv_pkgs
    em.py
    lark
    yaml
    _yaml
    catkin_pkg
    packaging
    pyparsing
    dateutil
    six.py
  )
  foreach(_vsp IN LISTS _venv_site_packages)
    if(IS_DIRECTORY "${_vsp}")
      foreach(_pkg IN LISTS _runtime_venv_pkgs)
        if(IS_DIRECTORY "${_vsp}/${_pkg}")
          install(
            DIRECTORY "${_vsp}/${_pkg}"
            DESTINATION "${_ext_site_packages_install_dir}"
            COMPONENT RuntimeLibraries
            PATTERN "__pycache__" EXCLUDE
            PATTERN "*.pyc" EXCLUDE
          )
        elseif(EXISTS "${_vsp}/${_pkg}")
          install(
            FILES "${_vsp}/${_pkg}"
            DESTINATION "${_ext_site_packages_install_dir}"
            COMPONENT RuntimeLibraries
          )
        endif()
      endforeach()
      # Also install compiled _yaml*.so / _yaml*.pyd extension modules if present
      file(GLOB _yaml_exts "${_vsp}/_yaml*.so" "${_vsp}/_yaml*.pyd")
      if(_yaml_exts)
        install(
          FILES ${_yaml_exts}
          DESTINATION "${_ext_site_packages_install_dir}"
          COMPONENT RuntimeLibraries
        )
      endif()
    endif()
  endforeach()
endif()

#-----------------------------------------------------------------------------
# macOS CPack bundle fixup configuration
#-----------------------------------------------------------------------------
if(APPLE)
  set(_fixup_lib_dirs
    "${MINIMAL_ROS_DIR}/lib"
    ${_vendor_lib_dirs}
  )
  if(EXISTS "/opt/homebrew")
    foreach(_hb_dir
      "/opt/homebrew/opt/openssl@3/lib"
      "/opt/homebrew/opt/spdlog/lib"
      "/opt/homebrew/opt/fmt/lib"
      "/opt/homebrew/opt/libyaml/lib"
      "/opt/homebrew/lib"
    )
      if(IS_DIRECTORY "${_hb_dir}")
        list(APPEND _fixup_lib_dirs "${_hb_dir}")
      endif()
    endforeach()
  endif()
  set(${EXTENSION_NAME}_FIXUP_BUNDLE_LIBRARY_DIRECTORIES "${_fixup_lib_dirs}"
    CACHE STRING "Additional library directories for macOS extension bundle fixup" FORCE)

  set(_fixup_candidate_patterns
    "${Slicer_INSTALL_QTLOADABLEMODULES_LIB_DIR}/libvtkSlicerROS2Module*.dylib"
    "${Slicer_INSTALL_THIRDPARTY_LIB_DIR}/*.dylib"
    "${_ext_install_root}lib/*.dylib"
    "${_ext_site_packages_install_dir}/*.so"
    "${_ext_site_packages_install_dir}/*/*.so"
    "${_ext_site_packages_install_dir}/*/*.dylib"
    "${_ext_site_packages_install_dir}/*/*/*.so"
  )
  set(${EXTENSION_NAME}_FIXUP_BUNDLE_CANDIDATES_PATTERNS "${_fixup_candidate_patterns}"
    CACHE STRING "Additional candidate glob patterns for macOS extension bundle fixup" FORCE)

  # NOTE: SlicerExtensionCPackBundleFixup splits each override on '|', so the
  # regex side must NOT contain '|'.
  set(_fixup_embedded_overrides
    "libvtkSlicerROS2ModuleMRML\\.dylib|${Slicer_QTLOADABLEMODULES_LIB_DIR}"
    "libvtkSlicerROS2ModuleLogic\\.dylib|${Slicer_QTLOADABLEMODULES_LIB_DIR}"
    "lib/liburdf_xml_parser\\.dylib|lib"
    "${PYTHON_SITE_PACKAGES_SUBDIR}/[^/]+\\.so$|${PYTHON_SITE_PACKAGES_SUBDIR}"
  )
  # Register each subdirectory under site-packages that contains compiled
  # extension modules so fixup updates them in place instead of relocating them
  # into lib/Slicer-X.Y/.
  set(_all_sp_dirs ${_mros_site_packages})
  if(DEFINED _venv_site_packages)
    list(APPEND _all_sp_dirs ${_venv_site_packages})
  endif()
  set(_sp_subdirs)
  foreach(_sp IN LISTS _all_sp_dirs)
    if(IS_DIRECTORY "${_sp}")
      file(GLOB_RECURSE _sp_bins RELATIVE "${_sp}" "${_sp}/*.so" "${_sp}/*.dylib")
      foreach(_bin IN LISTS _sp_bins)
        get_filename_component(_subdir "${_bin}" DIRECTORY)
        if(_subdir)
          list(APPEND _sp_subdirs "${_subdir}")
        endif()
      endforeach()
    endif()
  endforeach()
  list(REMOVE_DUPLICATES _sp_subdirs)
  foreach(_subdir IN LISTS _sp_subdirs)
    list(APPEND _fixup_embedded_overrides
      "${PYTHON_SITE_PACKAGES_SUBDIR}/${_subdir}/[^/]+\\.so$|${PYTHON_SITE_PACKAGES_SUBDIR}/${_subdir}"
      "${PYTHON_SITE_PACKAGES_SUBDIR}/${_subdir}/[^/]+\\.dylib$|${PYTHON_SITE_PACKAGES_SUBDIR}/${_subdir}"
    )
  endforeach()
  set(${EXTENSION_NAME}_FIXUP_BUNDLE_EMBEDDED_PATH_OVERRIDES "${_fixup_embedded_overrides}"
    CACHE STRING "Embedded path overrides for macOS extension bundle fixup" FORCE)

  # Strip host build-tree RPATHs, add relative @loader_path RPATHs, and ad-hoc
  # re-sign all modified Mach-O binaries after SlicerExtensionCPackBundleFixup.
  set(_macos_postfixup_script "${CMAKE_CURRENT_BINARY_DIR}/SlicerROS2MacOSPostFixup.cmake")
  configure_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/CMake/SlicerROS2MacOSPostFixup.cmake.in"
    "${_macos_postfixup_script}"
    @ONLY
  )
  list(APPEND CPACK_PRE_BUILD_SCRIPTS "${_macos_postfixup_script}")
elseif(UNIX)
  # Strip host build-tree RPATHs/RUNPATHs and set clean relative $ORIGIN paths
  # on all packaged ELF shared libraries before CPack creates the archive.
  set(_linux_postfixup_script "${CMAKE_CURRENT_BINARY_DIR}/SlicerROS2LinuxPostFixup.cmake")
  configure_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/CMake/SlicerROS2LinuxPostFixup.cmake.in"
    "${_linux_postfixup_script}"
    @ONLY
  )
  list(APPEND CPACK_PRE_BUILD_SCRIPTS "${_linux_postfixup_script}")
endif()

#-----------------------------------------------------------------------------
# Extension packaging (CPack + Config)
#-----------------------------------------------------------------------------
set(EXTENSION_CPACK_INSTALL_CMAKE_PROJECTS)
set(${EXTENSION_NAME}_CPACK_INSTALL_CMAKE_PROJECTS "${EXTENSION_CPACK_INSTALL_CMAKE_PROJECTS}"
  CACHE STRING "List of external projects to install" FORCE)

list(APPEND CPACK_INSTALL_CMAKE_PROJECTS "${CMAKE_BINARY_DIR};${EXTENSION_NAME};ALL;/")
list(APPEND CPACK_INSTALL_CMAKE_PROJECTS "${${EXTENSION_NAME}_CPACK_INSTALL_CMAKE_PROJECTS}")

include(${Slicer_EXTENSION_GENERATE_CONFIG})
include(${Slicer_EXTENSION_CPACK})
