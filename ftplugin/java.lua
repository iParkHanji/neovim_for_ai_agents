pcall(vim.cmd.packadd, "nvim-jdtls")
local ok_jdtls, jdtls = pcall(require, "jdtls")
if not ok_jdtls then
  return
end

-- For multi-module Gradle projects, prefer the top-level root (settings.gradle, gradlew)
-- over subproject markers (build.gradle) to get full dependency resolution.
local root_dir = require("jdtls.setup").find_root({ "settings.gradle", "settings.gradle.kts", "gradlew", "mvnw", ".git" })
  or require("jdtls.setup").find_root({ "build.gradle", "build.gradle.kts", "pom.xml" })
if not root_dir then
  return
end

local project_name = vim.fn.fnamemodify(root_dir, ":p:h:t")
local workspace_dir = vim.fn.stdpath("cache") .. "/jdtls-workspaces/" .. project_name

-- The jdtls launcher is on PATH or in the manual install under ~/.local/share/jdtls.
local function jdtls_executable()
  if vim.fn.executable("jdtls") == 1 then
    return "jdtls"
  end
  local manual = vim.fn.expand("~/.local/share/jdtls/bin/jdtls")
  if vim.fn.executable(manual) == 1 then
    return manual
  end
end

local jdtls_cmd = jdtls_executable()
if not jdtls_cmd then
  vim.notify_once("jdtls not found: not on PATH or in ~/.local/share/jdtls", vim.log.levels.WARN)
  return
end

-- jdtls needs JDK 21+; bin/jdtls-java finds one even when the default `java` is older.
local config = {
  cmd = {
    jdtls_cmd,
    "--java-executable",
    vim.fn.stdpath("config") .. "/bin/jdtls-java",
    "-data",
    workspace_dir,
  },
  root_dir = root_dir,
  handlers = {
    -- jdtls reports each startup step; with cmdheight=0 they open the message pager. Show errors only.
    ["language/status"] = function(_, result)
      if result and result.type == "Error" then
        vim.notify(result.message, vim.log.levels.ERROR)
      end
    end,
  },
  settings = {
    java = {
      import = {
        gradle = {
          java = {
            home = vim.env.JAVA_HOME,
          },
        },
      },
      configuration = {
        -- JDK 21 at the usual MacPorts or Debian/Ubuntu path, if present.
        runtimes = vim.tbl_filter(function(rt)
          return vim.fn.isdirectory(rt.path) == 1
        end, vim.fn.has("mac") == 1 and {
          { name = "JavaSE-21", path = "/opt/local/Library/Java/JavaVirtualMachines/jdk-21-eclipse-temurin.jdk/Contents/Home", default = true },
        } or {
          { name = "JavaSE-21", path = "/usr/lib/jvm/java-21-openjdk-amd64", default = true },
        }),
      },
    },
  },
  on_attach = function(_, bufnr)
    local map = function(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc })
    end

    map("<leader>jr", function()
      require("jdtls").organize_imports()
    end, "Java organize imports")
  end,
}

jdtls.start_or_attach(config)
