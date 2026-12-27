-- Cài VGD 3dsMax MCP: chép thư mục goi vào chỗ 3ds Max tự nạp của người dùng này. Không cần quyền quản trị.
(
	local failed = #()

	local source = getFilenamePath (getSourceFileName()) + "goi\\"
	local target = (systemTools.getEnvVariable "APPDATA") + "\\Autodesk\\ApplicationPlugins\\VGD_3dsMax_MCP\\"

	if (maxVersion())[1] < 24000 then
		messageBox "VGD 3dsMax MCP cần 3ds Max 2022 trở lên." title:"VGD 3dsMax MCP"
	else
	(
		-- Đúng các thư mục trong gói, thêm thư mục mới thì ghi thêm ở đây
		for folder in #("", "Contents\\", "Contents\\vgd_max_mcp\\") do
		(
			makeDir (target + folder) all:true
			for f in getFiles (source + folder + "*") do
			(
				local new = target + folder + filenameFromPath f
				if doesFileExist new do deleteFile new
				if not (copyFile f new) do append failed new
			)
		)
		if failed.count > 0 or not (doesFileExist (target + "PackageContents.xml")) then
			messageBox ("Chưa cài được. Đóng các cửa sổ 3ds Max khác rồi thử lại.\n" + (if failed.count > 0 then failed[1] else target)) title:"VGD 3dsMax MCP"
		else
			messageBox "Đã cài VGD 3dsMax MCP.\n\nĐóng rồi mở lại 3ds Max. Bảng điều khiển tự hiện ở lần mở đầu tiên, các lần sau vào menu VGD." title:"VGD 3dsMax MCP"
	)
)
