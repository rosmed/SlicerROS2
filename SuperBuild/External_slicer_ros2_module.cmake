set(proj slicer_ros2_module)

set(${proj}_DEPENDS "")

ExternalProject_Include_Dependencies(${proj} PROJECT_VAR proj)

set(slicer_ros2_module_SOURCE_DIR "" CACHE PATH "Path to local slicer_ros2_module source directory (optional)")

if(slicer_ros2_module_SOURCE_DIR AND EXISTS "${slicer_ros2_module_SOURCE_DIR}/CMakeLists.txt")
  message(STATUS "[SlicerROS2 SuperBuild] Using local slicer_ros2_module source: ${slicer_ros2_module_SOURCE_DIR}")
  ExternalProject_Add_Empty(${proj} DEPENDS ${${proj}_DEPENDS})
else()
  ExternalProject_SetIfNotDefined(
    ${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_REPOSITORY
    "https://github.com/rosmed/slicer_ros2_module.git"
    QUIET
  )
  ExternalProject_SetIfNotDefined(
    ${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_TAG
    "devel"
    QUIET
  )

  set(_srm_src_dir "${CMAKE_BINARY_DIR}/slicer_ros2_module")

  ExternalProject_Add(${proj}
    ${${proj}_EP_ARGS}
    GIT_REPOSITORY "${${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_REPOSITORY}"
    GIT_TAG "${${SUPERBUILD_TOPLEVEL_PROJECT}_${proj}_GIT_TAG}"
    SOURCE_DIR "${_srm_src_dir}"
    CONFIGURE_COMMAND ""
    BUILD_COMMAND ""
    INSTALL_COMMAND ""
    DEPENDS
      ${${proj}_DEPENDS}
  )

  set(slicer_ros2_module_SOURCE_DIR "${_srm_src_dir}")
endif()

mark_as_superbuild(slicer_ros2_module_SOURCE_DIR:PATH)
