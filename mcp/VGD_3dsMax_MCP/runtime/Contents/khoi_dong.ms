-- Bật phần nối khi 3ds Max mở xong. Lỗi ở đây thì ghi vào Listener, không làm hỏng lúc mở chương trình.
(
	local here = pathConfig.convertPathToAbsolute (getFilenamePath (getSourceFileName()))
	here = trimRight (substituteString here "\\" "/") "/"
	try
	(
		python.Execute ("import sys\np = r'''" + here + "'''\nsys.path.insert(0, p) if p not in sys.path else None\nimport vgd_max_mcp.main as m\nm.start()")
	)
	catch (format "VGD 3dsMax MCP: %\n" (getCurrentException()))

	-- Tới bản 2024 menu còn dùng menuMan và tự nhớ qua các lần mở, nên chỉ thêm khi chưa có
	if (maxVersion())[1] < 27000 do try
	(
		if menuMan.findMenu "VGD" == undefined do
		(
			local menu = menuMan.createMenu "VGD"
			menu.addItem (menuMan.createActionItem "VGD_3dsMax_MCP" "VGD") -1
			local bar = menuMan.getMainMenuBar()
			bar.addItem (menuMan.createSubMenuItem "VGD" menu) (bar.numItems() + 1)
			menuMan.updateMenuBar()
		)
	)
	catch (format "VGD 3dsMax MCP, menu: %\n" (getCurrentException()))
)
