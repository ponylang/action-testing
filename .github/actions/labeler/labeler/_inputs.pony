use "json"

class val _Target
  let owner: String
  let repo: String
  let number: I64

  new val parse(data: String) ? =>
    let event = JSONNav(JSONParser.parse(data) as JSONValue)
    let parts = event("repository")("full_name").as_string()?.split_by("/")
    if parts.size() != 2 then error end
    owner = parts(0)?
    repo = parts(1)?
    number =
      try event("issue")("number").as_i64()?
      else event("pull_request")("number").as_i64()?
      end
    if (owner.size() == 0) or (repo.size() == 0) or (number <= 0) then
      error
    end

class val _Changes
  let additions: Array[String] val
  let removals: Array[String] val

  new val create(add: String, remove: String) ? =>
    removals = _names(remove)
    for name in removals.values() do
      if (name == ".") or (name == "..") then error end
    end
    additions = _names(add, removals)
    if (additions.size() == 0) and (removals.size() == 0) then error end

  fun tag _names(raw: String, skip: Array[String] val = [])
    : Array[String] val
  =>
    let names = recover trn Array[String] end
    for part in raw.split(",").values() do
      let name: String = recover val part.clone() .> strip() end
      if name.size() == 0 then continue end
      if _contains(skip, name) or _contains(names, name) then continue end
      names.push(name)
    end
    consume names

  fun tag _contains(names: Array[String] box, name: String): Bool =>
    for other in names.values() do
      if other.lower() == name.lower() then return true end
    end
    false
