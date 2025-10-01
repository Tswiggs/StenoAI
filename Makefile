.PHONY: build run clean test

build:
	@echo "Building MeetingRecorder for arm64..."
	swift build -c release --arch arm64
	@echo "Build complete!"

run:
	@echo "Running MeetingRecorder..."
	swift run

test:
	@echo "Running tests..."
	swift test

clean:
	swift package clean
	rm -rf .build

install: build
	@echo "Installing to /usr/local/bin..."
	cp .build/release/MeetingRecorder /usr/local/bin/
	@echo "Installed! Run 'MeetingRecorder' to start."
