-- Bật phần nối khi 3ds Max mở xong. Lỗi ở đây thì ghi vào Listener, không làm hỏng lúc mở chương trình.
(
	local here = pathConfig.convertPathToAbsolute (getFilenamePath (getSourceFileName()))
	here = trimRight (substituteString here "\\" "/") "/"
	try
	(
		python.Execute ("import sys\np = r'''" + here + "'''\nsys.path.insert(0, p) if p not in sys.path else None\nimport vgd_max_mcp.main as m\nm.launch()")
	)
	catch (format "VGD 3dsMax MCP: %\n" (getCurrentException()))

	-- Tới bản 2024 menu còn dùng menuMan và tự nhớ qua các lần mở, nên chỉ thêm khi chưa có
	if (maxVersion())[1] < 27000 do try
	(
		local menu = menuMan.findMenu "VGD"
		local changed = false
		if menu == undefined do
		(
			menu = menuMan.createMenu "VGD"
			local bar = menuMan.getMainMenuBar()
			bar.addItem (menuMan.createSubMenuItem "VGD" menu) (bar.numItems() + 1)
			menu.addItem (menuMan.createActionItem "VGD_3dsMax_MCP" "VGD") -1
			changed = true
		)
		-- Máy đã có menu từ bản trước thì chỉ thêm mục còn thiếu
		local titles = for i = 1 to menu.numItems() collect ((menu.getItem i).getTitle())
		if findItem titles "VGD AI Chat" == 0 do
		(
			local item = menuMan.createActionItem "VGD_AI_Chat" "VGD"
			item.setTitle "VGD AI Chat"
			item.setUseCustomTitle true
			menu.addItem item 1
			changed = true
		)
		if changed do menuMan.updateMenuBar()
	)
	catch (format "VGD 3dsMax MCP, menu: %\n" (getCurrentException()))
)
