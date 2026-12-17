//go:build !darwin

package archive

func withCaptureIOPolicy(fn func()) { fn() }

func raiseWriterIO() func() { return func() {} }
