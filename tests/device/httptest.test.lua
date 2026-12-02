local function shows(calc, text)
  return table.concat(calc:screen_text(), "\n"):find(text, 1, true) ~= nil
end

test("HTTPTEST", function(calc)
  calc:send("bin/HTTPTEST.8xp")
  for name in io.open("ci/files.txt"):lines() do
    calc:send("ci/" .. name)
  end
  calc:launch("INSTALL")
  for _ = 1, 600 do
    if shows(calc, "Delete installer") then break end
    calc:run{frames = 10}
  end
  calc:press("left", "enter")
  calc:usb_attach("ethernet", {aliases = {["192.168.84.1"] = "127.0.0.1"}})
  calc:run{until_stable = true}
  calc:launch("HTTPTEST")
  for _ = 1, 1500 do
    calc:run{frames = 60}
    for _, v in ipairs(calc:variables()) do
      if v.name == "HTTPLOG" and v.archived then
        local log = calc:memory(v.address + 2, v.size)
        local out = io.open("HTTPLOG.txt", "w")
        out:write(log)
        out:close()
        print(log)
        local passed, failed = log:match("DONE pass (%d+) fail (%d+)")
        expect(passed ~= nil):to_be(true)
        expect(tonumber(failed)):to_be(0)
        expect(tonumber(passed) > 0):to_be(true)
        return
      end
    end
  end
  error("HTTPTEST did not finish")
end)
