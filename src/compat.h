// Mem Redux
// Copyright (c) 2026 Mem Redux contributors
//
// Compatibility layer for the private generation of the Henry++ routine
// library that upstream Mem Reduct builds against. The public routine
// release lacks a small set of helpers used by src/main.c, and several
// config entry points carry a trailing reserved argument in the private
// generation. Everything below is implemented on top of the public
// routine release and plain Win32/comctl32 calls.

#pragma once

//
// Minimal definitions from the public DDK mountmgr.h interface.
// The header is not shipped with the Windows SDK; upstream relied on the
// private routine library to include it.
//
#ifndef MOUNTMGR_DEVICE_NAME
#define MOUNTMGRCONTROLTYPE 0x0000006D // 'm'

#define MOUNTMGR_DEVICE_NAME L"\\Device\\MountPointManager"
#define MOUNTMGR_VOLUME_MOUNT_POINT_GUID L"\\??\\Volume{"

typedef struct _MOUNTMGR_MOUNT_POINT
{
	ULONG SymbolicLinkNameOffset;
	USHORT SymbolicLinkNameLength;
	ULONG UniqueIdOffset;
	USHORT UniqueIdLength;
	ULONG DeviceNameOffset;
	USHORT DeviceNameLength;
} MOUNTMGR_MOUNT_POINT, *PMOUNTMGR_MOUNT_POINT;

typedef struct _MOUNTMGR_MOUNT_POINTS
{
	ULONG Size;
	ULONG NumberOfMountPoints;
	MOUNTMGR_MOUNT_POINT MountPoints[1];
} MOUNTMGR_MOUNT_POINTS, *PMOUNTMGR_MOUNT_POINTS;

#define IOCTL_MOUNTMGR_QUERY_POINTS CTL_CODE (MOUNTMGRCONTROLTYPE, 2, METHOD_BUFFERED, FILE_ANY_ACCESS)

#define MOUNTMGR_IS_VOLUME_NAME(s) \
	((s)->Length >= (sizeof (MOUNTMGR_VOLUME_MOUNT_POINT_GUID) - sizeof (WCHAR)) && \
		RtlEqualMemory ((s)->Buffer, MOUNTMGR_VOLUME_MOUNT_POINT_GUID, sizeof (MOUNTMGR_VOLUME_MOUNT_POINT_GUID) - sizeof (WCHAR)))
#endif // MOUNTMGR_DEVICE_NAME

#include "routine.h"

//
// Config: the newer generation carries a trailing reserved argument.
//

static FORCEINLINE BOOLEAN _r_config_invertboolean_impl (
	_In_ LPCWSTR key_name,
	_In_ BOOLEAN def_value
)
{
	BOOLEAN value;

	value = !_r_config_getboolean (key_name, def_value);
	_r_config_setboolean (key_name, value);

	return value;
}

#define _r_config_getboolean(key, def, ...) _r_config_getboolean (key, def)
#define _r_config_getlong(key, def, ...) _r_config_getlong (key, def)
#define _r_config_getulong(key, def, ...) _r_config_getulong (key, def)
#define _r_config_getfont(key, font, dpi, ...) _r_config_getfont (key, font, dpi)
#define _r_config_setboolean(key, val, ...) _r_config_setboolean (key, val)
#define _r_config_setlong(key, val, ...) _r_config_setlong (key, val)
#define _r_config_setulong(key, val, ...) _r_config_setulong (key, val)
#define _r_config_setfont(key, font, dpi, ...) _r_config_setfont (key, font, dpi)
#define _r_config_invertboolean(key, def, ...) _r_config_invertboolean_impl (key, def)

//
// Buttons
//

static FORCEINLINE BOOLEAN _r_button_ischecked (
	_In_ HWND hwnd,
	_In_ INT ctrl_id
)
{
	return (BOOLEAN)(SendMessageW (GetDlgItem (hwnd, ctrl_id), BM_GETCHECK, 0, 0) == BST_CHECKED);
}

static FORCEINLINE VOID _r_button_setcheck (
	_In_ HWND hwnd,
	_In_ INT ctrl_id,
	_In_ BOOLEAN is_checked
)
{
	SendMessageW (GetDlgItem (hwnd, ctrl_id), BM_SETCHECK, is_checked ? BST_CHECKED : BST_UNCHECKED, 0);
}

static FORCEINLINE VOID _r_button_setshield (
	_In_ HWND hwnd,
	_In_ INT ctrl_id,
	_In_ BOOLEAN is_enable
)
{
	SendMessageW (GetDlgItem (hwnd, ctrl_id), BCM_SETSHIELD, 0, is_enable);
}

static FORCEINLINE VOID _r_button_setmargins (
	_In_ HWND hwnd,
	_In_ INT ctrl_id,
	_In_ ULONG dpi_value
)
{
	// Keep the label centered in the non-arrow area of split buttons.
	// Magic numbers tuned to match the upstream rendering (see #229/#271 work).
	RECT margins;

	margins.left = 0;
	margins.top = 0;
	margins.right = MulDiv (14, (INT)dpi_value, USER_DEFAULT_SCREEN_DPI);
	margins.bottom = 0;

	SendMessageW (GetDlgItem (hwnd, ctrl_id), BCM_SETTEXTMARGIN, 0, (LPARAM)&margins);
}

//
// Window
//

static FORCEINLINE LRESULT _r_wnd_sendcommand (
	_In_ HWND hwnd,
	_In_ INT ctrl_id,
	_In_ WORD code
)
{
	return SendMessageW (hwnd, WM_COMMAND, MAKEWPARAM (ctrl_id, code), (LPARAM)GetDlgItem (hwnd, ctrl_id));
}

//
// System
//

static FORCEINLINE UINT_PTR _r_sys_settimer (
	_In_ HWND hwnd,
	_In_ UINT_PTR id_event,
	_In_ ULONG interval,
	_In_ TIMERPROC callback
)
{
	return SetTimer (hwnd, id_event, interval, callback);
}

//
// File system
//

static NTSTATUS _r_fs_getvolumemountpoints (
	_Outptr_ PMOUNTMGR_MOUNT_POINTS* mountpoints,
	_In_ HANDLE hdevice
)
{
	PMOUNTMGR_MOUNT_POINTS points;
	ULONG size;
	ULONG error_code;
	DWORD return_length;
	INT i;

	size = 0x1000;

	for (i = 0; i < 8; i++)
	{
		points = _r_mem_allocate (size);

		if (!points)
			return STATUS_NO_MEMORY;

		if (DeviceIoControl (hdevice, IOCTL_MOUNTMGR_QUERY_POINTS, NULL, 0, points, size, &return_length, NULL))
		{
			*mountpoints = points;

			return STATUS_SUCCESS;
		}

		error_code = GetLastError ();

		if (error_code == ERROR_MORE_DATA && points->Size > size)
			size = points->Size;

		_r_mem_free (points);

		if (error_code != ERROR_MORE_DATA)
			return _r_sys_doserrortontstatus (error_code);
	}

	return STATUS_UNSUCCESSFUL;
}

//
// Logging: the newer generation takes (level, guid, title, description, status),
// the public release takes (level, guid, title, error_code, description).
//

static FORCEINLINE VOID _r_log_compat (
	_In_ R_LOG_LEVEL log_level,
	_In_opt_ LPCGUID tray_guid,
	_In_ LPCWSTR title,
	_In_opt_ LPCWSTR description,
	_In_ NTSTATUS status
)
{
	_r_log (log_level, tray_guid, title, (LONG)status, description);
}

//
// Tray: the public release returns void; upstream tests the result to fall
// back to a message box. Assume balloon delivery and keep the silent path.
//

static FORCEINLINE BOOLEAN _r_tray_popup_compat (
	_In_ HWND hwnd,
	_In_ LPCGUID tray_guid,
	_In_opt_ ULONG flags,
	_In_opt_ LPCWSTR title,
	_In_opt_ LPCWSTR text
)
{
	_r_tray_popup (hwnd, tray_guid, flags, title, text);

	return TRUE;
}

//
// Processes: the newer generation passes the file name as a counted string
// reference; the public release takes a null-terminated path.
//

static FORCEINLINE NTSTATUS _r_sys_createprocess_compat (
	_In_ PR_STRINGREF file_ref,
	_In_opt_ LPCWSTR command_line,
	_In_opt_ LPCWSTR directory,
	_In_ BOOLEAN is_wait
)
{
	WCHAR file_name[MAX_PATH];
	ULONG_PTR length;

	length = file_ref->length / sizeof (WCHAR);

	if (length == 0 || length >= RTL_NUMBER_OF (file_name))
		return STATUS_INVALID_PARAMETER;

	RtlCopyMemory (file_name, file_ref->buffer, file_ref->length);
	file_name[length] = UNICODE_NULL;

	return _r_sys_createprocess (file_name, (LPWSTR)command_line, (LPWSTR)directory, is_wait);
}

//
// Error dialogs: the newer generation takes (hwnd, title, description, error_code, type),
// the public release takes (hwnd, title, error_code, description, type).
//

static FORCEINLINE NTSTATUS _r_show_errormessage_compat (
	_In_opt_ HWND hwnd,
	_In_opt_ LPCWSTR title,
	_In_opt_ LPCWSTR description,
	_In_ LONG error_code,
	_In_ R_ERROR_TYPE type
)
{
	return _r_show_errormessage (hwnd, title, error_code, description, type);
}

//
// Hashtables: the newer generation enumerates with a ULONG hash code.
//

static FORCEINLINE BOOLEAN _r_obj_enumhashtable_compat (
	_In_ PR_HASHTABLE hashtable,
	_Out_opt_ PVOID_PTR entry_ptr,
	_Out_opt_ PULONG hash_code_ptr,
	_Inout_ PULONG_PTR enum_key
)
{
	ULONG_PTR hash_code = 0;
	BOOLEAN result;

	result = _r_obj_enumhashtable (hashtable, entry_ptr, hash_code_ptr ? &hash_code : NULL, enum_key);

	if (hash_code_ptr)
		*hash_code_ptr = (ULONG)hash_code;

	return result;
}

//
// Macros mapping the newer-generation call shapes onto the implementations above.
//

#define _r_config_getlong64(key, def, ...) _r_config_getlong64 (key, def)
#define _r_config_setlong64(key, val, ...) _r_config_setlong64 (key, val)
#define _r_log(level, guid, title, desc, status) _r_log_compat (level, guid, title, desc, status)
#define _r_tray_popup(...) _r_tray_popup_compat (__VA_ARGS__)
#define _r_sys_createprocess(file, ...) _r_sys_createprocess_compat (file, __VA_ARGS__)
#define _r_sys_setprocessprivilege(hwnd, ...) _r_sys_setprocessprivilege (__VA_ARGS__)
#define _r_show_errormessage(hwnd, title, desc, code, type) _r_show_errormessage_compat (hwnd, title, desc, code, type)
#define _r_obj_enumhashtable(hashtable, entry, hash_ptr, key) _r_obj_enumhashtable_compat (hashtable, entry, hash_ptr, key)
