with import <nixpkgs> { config.allowUnfree = true; };
mkShell {
  buildInputs = [
    llvmPackages.clang-unwrapped                  # DEV=CPU:CLANG
    #cmake
    cudatoolkit                                   # DEV=CUDA:*
    pre-commit
    (python3.withPackages (p: with p; [
      ipython
      python-lsp-server
    ]))
    ruff
    uv
  ];
  LD_LIBRARY_PATH = lib.makeLibraryPath [
    # only enable one LLVM at a time
    #(lib.getLib pkgs.llvm)                        # DEV=CPU:LLVM, DEV=CUDA:*
    # CPU:LVP requires LLVM 20, not 21
    llvmPackages_20.libllvm                       # DEV=CPU:{LLVM,LVP}, DEV=CUDA:*
    zlib                                          # DEV=CPU:LVP
    zstd                                          # DEV=CPU:LVP
    vulkan-loader                                 # DEV=WEBGPU
  ];
  LIBC_PATH = "${glibc}/lib";                     # DEV=CPU:*, DEV=CUDA:*
  CUDA_PATH = "${linuxPackages.nvidiaPackages.legacy_580}/lib/libcuda.so";  # DEV=CUDA:*
  NVRTC_PATH = "${cudatoolkit}/lib/libnvrtc.so";  # DEV=CUDA:*
  OPENCL_PATH = "${ocl-icd}/lib/libOpenCL.so";    # DEV=CL
  TCC_PATH = "${tinycc.lib}/lib/libtcc.so";       # DEV=CPU:TCC
  shellHook = ''
    export CC="clang"                             # DEV=CPU:CLANG
    uv venv --allow-existing && source .venv/bin/activate
    uv pip install numpy
    # DEV=CPU:LVP
    # NOTE: DEV=CPU:LVP must be set for `python -m tinygrad.device` to report PASS for
    # LVP; this seems to be because it will select the incorrect lib otherwise
    uv pip install tinymesa
    # DEV=WEBGPU
    uv pip install dawn-python
    export WEBGPU_PATH=$(python -c "import pydawn, pathlib; print(pathlib.Path(pydawn.__file__).parent/'lib/libwebgpu_dawn_x86_64.so')")
  '';
}
