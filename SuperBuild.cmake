#-----------------------------------------------------------------------------
# SuperBuild.cmake
#
# Builds minimal_ros2, assimp, fetches slicer_ros2_module, and then builds the
# SlicerROS2 inner extension project against them.
#-----------------------------------------------------------------------------

#-----------------------------------------------------------------------------
# External project common settings
#-----------------------------------------------------------------------------
set(ep_common_c_flags "${CMAKE_C_FLAGS_INIT} ${ADDITIONAL_C_FLAGS}")
set(ep_common_cxx_flags "${CMAKE_CXX_FLAGS_INIT} ${ADDITIONAL_CXX_FLAGS}")

#-----------------------------------------------------------------------------
# Top-level "external" project
#-----------------------------------------------------------------------------
foreach(dep ${EXTENSION_DEPENDS})
  if(NOT "${dep}" STREQUAL "NA")
    mark_as_superbuild(${dep}_DIR)
  endif()
endforeach()

set(proj ${SUPERBUILD_TOPLEVEL_PROJECT})

# Project dependencies
set(${proj}_DEPENDS
  minimal_ros2
  assimp
  slicer_ros2_module
)

ExternalProject_Include_Dependencies(${proj}
  PROJECT_VAR proj
  SUPERBUILD_VAR ${EXTENSION_NAME}_SUPERBUILD
)

ExternalProject_Add(${proj}
  ${${proj}_EP_ARGS}
  DOWNLOAD_COMMAND ""
  INSTALL_COMMAND ""
  SOURCE_DIR ${CMAKE_CURRENT_SOURCE_DIR}
  BINARY_DIR ${EXTENSION_BUILD_SUBDIRECTORY}
  CMAKE_CACHE_ARGS
    # Compiler settings
    -DCMAKE_C_COMPILER:FILEPATH=${CMAKE_C_COMPILER}
    -DCMAKE_C_FLAGS:STRING=${ep_common_c_flags}
    -DCMAKE_CXX_COMPILER:FILEPATH=${CMAKE_CXX_COMPILER}
    -DCMAKE_CXX_FLAGS:STRING=${ep_common_cxx_flags}
    -DCMAKE_CXX_STANDARD:STRING=${CMAKE_CXX_STANDARD}
    -DCMAKE_CXX_STANDARD_REQUIRED:BOOL=${CMAKE_CXX_STANDARD_REQUIRED}
    -DCMAKE_CXX_EXTENSIONS:BOOL=${CMAKE_CXX_EXTENSIONS}
    # Output directories
    -DCMAKE_RUNTIME_OUTPUT_DIRECTORY:PATH=${CMAKE_RUNTIME_OUTPUT_DIRECTORY}
    -DCMAKE_LIBRARY_OUTPUT_DIRECTORY:PATH=${CMAKE_LIBRARY_OUTPUT_DIRECTORY}
    -DCMAKE_ARCHIVE_OUTPUT_DIRECTORY:PATH=${CMAKE_ARCHIVE_OUTPUT_DIRECTORY}
    # Superbuild
    -D${EXTENSION_NAME}_SUPERBUILD:BOOL=OFF
    -DEXTENSION_SUPERBUILD_BINARY_DIR:PATH=${${EXTENSION_NAME}_BINARY_DIR}
    -DSlicerROS2_USE_MINIMAL_ROS:BOOL=ON
    -DSlicerROS2_BUILD_SLICER_EXTENSION:BOOL=ON
    -DMINIMAL_ROS_DIR:PATH=${MINIMAL_ROS_DIR}
    -DMINIMAL_ROS_VENV_DIR:PATH=${MINIMAL_ROS_VENV_DIR}
    -DASSIMP_DIR:PATH=${ASSIMP_DIR}
    -Dslicer_ros2_module_SOURCE_DIR:PATH=${slicer_ros2_module_SOURCE_DIR}
  DEPENDS
    ${${proj}_DEPENDS}
)

ExternalProject_AlwaysConfigure(${proj})
