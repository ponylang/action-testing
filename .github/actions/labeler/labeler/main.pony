use "cli"
use "files"
use "net"
use "pony_test"
use req = "github_rest_api/request"

actor Main
  """
  Change labels on the issue or pull request in the GitHub event.
  """
  new create(env: Env) =>
    """
    Validate the workflow inputs before sending any requests.
    """
    ifdef "labeler_tests" then
      PonyTest(env, _Tests)
    else
      let vars = EnvVars(env.vars)
      let changes =
        try
          _Changes(
            vars.get_or_else("LABELER_ADD", ""),
            vars.get_or_else("LABELER_REMOVE", ""))?
        else
          _Fail(
            env,
            "Specify add-labels or remove-labels. " +
              "You cannot remove '.' or '..'.")
          return
        end
      let target =
        try
          let path = FilePath(FileAuth(env.root), vars("GITHUB_EVENT_PATH")?)
          let file = File.open(path)
          if file.errno() isnt FileOK then error end
          let data: String val = file.read_string(file.size())
          let status = file.errno()
          file.dispose()
          if status isnt FileOK then error end
          _Target.parse(data)?
        else
          _Fail(env, "No issue or pull request in GITHUB_EVENT_PATH.")
          return
        end
      let token =
        match req.MakeGitHubToken(vars.get_or_else("LABELER_TOKEN", ""))
        | let valid: req.GitHubToken => valid
        else
          _Fail(env, "Set repo-token to a valid GitHub token.")
          return
        end
      let ssl =
        try
          recover val
            SSLContext
              .> set_client_verify(true)
              .> set_authority(
                FilePath(FileAuth(env.root), "/etc/ssl/certs/ca-certificates.crt"))?
          end
        else
          _Fail(env, "Cannot load the TLS certificate authorities.")
          return
        end
      let auth = TCPConnectAuth(env.root)
      let creds = req.Credentials(auth, token where ssl_ctx' = ssl)
      _Labeler(env, target, changes, creds).start()
    end

primitive _Fail
  fun apply(env: Env, message: String) =>
    env.err.print(message)
    env.exitcode(1)
