use gh = "github_rest_api"
use req = "github_rest_api/request"

class val _Labeler
  let _env: Env
  let _target: _Target
  let _changes: _Changes
  let _creds: req.Credentials

  new val create(
    env: Env,
    target: _Target,
    changes: _Changes,
    creds: req.Credentials)
  =>
    _env = env
    _target = target
    _changes = changes
    _creds = creds

  fun val start() =>
    if _changes.additions.size() > 0 then
      gh.AddIssueLabels(
        _target.owner,
        _target.repo,
        _target.number,
        _changes.additions,
        _creds)
        .next[None](this~_added())
    else
      _remove(0)
    end

  fun val _added(result: gh.IssueLabelsOrError) =>
    match \exhaustive\ result
    | let labels: Array[gh.Label] val => _remove(0)
    | let err: req.RequestError => _failed("add labels", err)
    end

  fun val _remove(index: USize) =>
    try
      let name = _changes.removals(index)?
      gh.RemoveIssueLabel(
        _target.owner,
        _target.repo,
        _target.number,
        name,
        _creds)
        .next[None](this~_removed(index, name))
    else
      _env.out.print("Finished updating labels on #" + _target.number.string())
    end

  fun val _removed(index: USize, name: String, result: gh.IssueLabelsOrError) =>
    match \exhaustive\ result
    | let labels: Array[gh.Label] val => _remove(index + 1)
    | let err: req.UnexpectedStatus if err.status() == 404 =>
      // A missing label and an inaccessible issue can both give a 404.
      gh.GetIssue(_target.owner, _target.repo, _target.number, _creds)
        .next[None](this~_checked(index, name))
    | let err: req.RequestError => _failed("remove a label", err)
    end

  fun val _checked(index: USize, name: String, result: gh.IssueOrError) =>
    match \exhaustive\ result
    | let issue: gh.Issue =>
      for label in issue.labels.values() do
        if label.name.lower() == name.lower() then
          _Fail(_env, "GitHub returned 404 but the label is still present.")
          return
        end
      end
      _remove(index + 1)
    | let err: req.RequestError => _failed("verify label removal", err)
    end

  fun val _failed(operation: String, err: req.RequestError) =>
    let reason =
      match err
      | let status: req.UnexpectedStatus => status.message()
      | let limit: req.RateLimited => "GitHub rate limit exceeded"
      else "GitHub request or response failed"
      end
    _Fail(
      _env,
      "Could not " + operation + ". " + reason +
        ". Check the labels before retrying. Changes may have taken effect.")
