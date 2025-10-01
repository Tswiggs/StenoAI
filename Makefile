.PHONY: build run clean

build:
	@echo "Building MeetingRecorder..."
	swift build -c release
	@echo "Build complete!"

run:
	@echo "Running MeetingRecorder..."
	swift run

clean:
	swift package clean
	rm -rf .build

install: build
	@echo "Installing to /usr/local/bin..."
	cp .build/release/MeetingRecorder /usr/local/bin/
	@echo "Installed! Run 'MeetingRecorder' to start."
