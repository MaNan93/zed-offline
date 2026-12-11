# zed-offline

Phase 1: portable Vulkan CPU rendering test for Rocky Linux 8.10 x86_64, glibc 2.28. No root or network required on target. No Zed build yet.

Download the workflow artifact, extract the inner tar.gz, then run `bash run.sh info` and `bash run.sh cube` from the extracted directory in your X11 session. The cube must actually display and animate. CI uses Xvfb; remote X11 remains a separate acceptance test.

The bundle uses a private Mesa Lavapipe and loader; it does not modify system libraries or global environment variables. Build failures are not treated as success.
