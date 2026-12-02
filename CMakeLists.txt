cmake_minimum_required(VERSION 3.25...3.31 FATAL_ERROR)

project(SlicerROS2)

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
# Extension dependencies
#-----------------------------------------------------------------------------
find_package(Slicer REQUIRED)
include(${Slicer_USE_FILE})
mark_as_superbuild(Slicer_DIR)

find_package(Git REQUIRED)
mark_as_superbuild(GIT_EXECUTABLE)

#-----------------------------------------------------------------------------
# SuperBuild setup
#-----------------------------------------------------------------------------
option(${EXTENSION_NAME}_SUPERBUILD "Build ${EXTENSION_NAME} and the projects it depends on." ON)
mark_as_advanced(${EXTENSION_NAME}_SUPERBUILD)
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
# Launcher settings for running from the build tree (SlicerWithSlicerROS2)
#-----------------------------------------------------------------------------
set(EXTENSION_LIBRARY_PATHS_BUILD "${MINIMAL_ROS_DIR}/lib")
file(GLOB _vendor_lib_dirs "${MINIMAL_ROS_DIR}/opt/*/lib")
foreach(_vdir IN LISTS _vendor_lib_dirs)
  if(IS_DIRECTORY "${_vdir}")
    list(APPEND EXTENSION_LIBRARY_PATHS_BUILD "${_vdir}")
  endif()
endforeach()
if(WIN32)
  list(APPEND EXTENSION_LIBRARY_PATHS_BUILD "${MINIMAL_ROS_DIR}/bin")
endif()

set(EXTENSION_PYTHONPATH_BUILD)
file(GLOB _mros_sp_dirs
  "${MINIMAL_ROS_DIR}/lib/python*/site-packages"
  "${MINIMAL_ROS_DIR}/Lib/site-packages"
  "${MINIMAL_ROS_VENV_DIR}/lib/python*/site-packages"
  "${MINIMAL_ROS_VENV_DIR}/Lib/site-packages"
)
foreach(_sp IN LISTS _mros_sp_dirs)
  if(IS_DIRECTORY "${_sp}")
    list(APPEND EXTENSION_PYTHONPATH_BUILD "${_sp}")
  endif()
endforeach()

set(EXTENSION_LAUNCHER_SETTINGS_ENVVARS
  "AMENT_PREFIX_PATH=${MINIMAL_ROS_DIR}"
)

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

if(EXISTS "${MINIMAL_ROS_DIR}/lib")
  install(
    DIRECTORY "${MINIMAL_ROS_DIR}/lib/"
    DESTINATION "${Slicer_INSTALL_THIRDPARTY_LIB_DIR}"
    COMPONENT RuntimeLibraries
    FILES_MATCHING ${_shlib_patterns}
    PATTERN "python*" EXCLUDE
    PATTERN "cmake" EXCLUDE
    PATTERN "pkgconfig" EXCLUDE
  )
endif()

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
endif()

# 4. ROS 2 Python packages (rclpy, rosidl_runtime_py, message/service bindings)
file(GLOB _mros_site_packages
  "${MINIMAL_ROS_DIR}/lib/python*/site-packages"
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
    "${_ext_site_packages_install_dir}/*/*.so"
    "${_ext_site_packages_install_dir}/*/*.dylib"
    "${_ext_site_packages_install_dir}/*/*/*.so"
  )
  set(${EXTENSION_NAME}_FIXUP_BUNDLE_CANDIDATES_PATTERNS "${_fixup_candidate_patterns}"
    CACHE STRING "Additional candidate glob patterns for macOS extension bundle fixup" FORCE)

  # Ensure Python C extensions inside site-packages resolve against @rpath libraries
  set(_fixup_embedded_overrides
    "${PYTHON_SITE_PACKAGES_SUBDIR}/.*\\.(so|dylib)|${PYTHON_SITE_PACKAGES_SUBDIR}"
  )
  set(${EXTENSION_NAME}_FIXUP_BUNDLE_EMBEDDED_PATH_OVERRIDES "${_fixup_embedded_overrides}"
    CACHE STRING "Embedded path overrides for macOS extension bundle fixup" FORCE)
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
