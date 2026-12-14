//go:build windows

package main

import (
	"syscall"
	"unsafe"
)

func showError(text string) {
	user32 := syscall.NewLazyDLL("user32.dll")
	p, _ := syscall.UTF16PtrFromString(text)
	t, _ := syscall.UTF16PtrFromString("Everary")
	user32.NewProc("MessageBoxW").Call(0, uintptr(unsafe.Pointer(p)), uintptr(unsafe.Pointer(t)), 0x10)
}
