use "pony_test"

primitive \nodoc\ _Tests is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestTarget)
    test(_TestChanges)

class \nodoc\ iso _TestTarget is UnitTest
  fun name(): String => "labeler/target"

  fun apply(h: TestHelper) ? =>
    let prefix = """{"repository":{"full_name":"ponylang/action-testing"},"""
    for key in ["issue"; "pull_request"].values() do
      let data: String = prefix + "\"" + key + "\":{\"number\":"
      let target = _Target.parse(data + "42}}")?
      h.assert_eq[String]("ponylang", target.owner)
      h.assert_eq[String]("action-testing", target.repo)
      h.assert_eq[I64](42, target.number)
      let invalid0: String = data + "0}}"
      h.assert_error({()? => _Target.parse(invalid0)? })
      let invalid1: String = data + "-1}}"
      h.assert_error({()? => _Target.parse(invalid1)? })
    end
    let invalid2: String = prefix + "\"number\":1}"
    h.assert_error({()? => _Target.parse(invalid2)? })
    h.assert_error({()? => _Target.parse("garbage")? })
    h.assert_error({()? =>
      _Target.parse("""{"repository":{"full_name":"/r"},"issue":{"number":1}}""")?
    })

class \nodoc\ iso _TestChanges is UnitTest
  fun name(): String => "labeler/changes"

  fun apply(h: TestHelper) ? =>
    let both = _Changes(" a, ,A, b, discuss during sync ", " B, c,c")?
    h.assert_array_eq[String](["a"; "discuss during sync"], both.additions)
    h.assert_array_eq[String](["B"; "c"], both.removals)
    h.assert_array_eq[String](
      ["status - new"],
      _Changes("status - new", "")?.additions)
    h.assert_array_eq[String](["a/b"], _Changes("", "a/b")?.removals)
    h.assert_error({()? => _Changes(", ", " ,")? })
    h.assert_error({()? => _Changes("a", "b, .")? })
    h.assert_error({()? => _Changes("", "..")? })
