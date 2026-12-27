-- Lệnh mở bảng VGD 3dsMax MCP và mục menu VGD. Nạp trước khi 3ds Max dựng menu (bản 2025 trở lên chỉ nhận menu lúc này).
macroScript VGD_3dsMax_MCP category:"VGD" buttonText:"VGD MCP" toolTip:"VGD 3dsMax MCP"
(
	on execute do python.Execute "import vgd_max_mcp.main as m; m.toggle()"
)

macroScript VGD_AI_Chat category:"VGD" buttonText:"VGD AI Chat" toolTip:"VGD AI Chat"
(
	on execute do python.Execute "import vgd_max_mcp.main as m; m.toggle_chat()"
)

(
	-- 3ds Max 2025 là 27000. Bản đó thay hẳn hệ menu
	if (maxVersion())[1] >= 27000 then
	(
		global VGD_McpMenu
		fn VGD_McpMenu =
		(
			local bar = (callbacks.notificationParam()).mainMenuBar
			local menu = bar.CreateSubMenu "6E8E0F52-1D0B-4C67-9C0E-6B7B2B1A7F10" "VGD"
			menu.CreateAction "8C1B7A54-3E0D-4F5B-A6C2-91D47E2B5F30" 647394 "VGD_AI_Chat`VGD" title:"VGD AI Chat"
			menu.CreateAction "B2A1D0E3-52C4-4B0E-8F39-0C5E6A7D8F11" 647394 "VGD_3dsMax_MCP`VGD" title:"VGD 3dsMax MCP"
		)
		callbacks.removeScripts id:#vgdMcpMenu
		callbacks.addScript #cuiRegisterMenus VGD_McpMenu id:#vgdMcpMenu
	)
)
