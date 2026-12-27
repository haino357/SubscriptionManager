# 開発用コマンド集（`make help` で一覧を表示）

PROJECT := SubscriptionManager.xcodeproj
SCHEME := SubscriptionManager
SOURCES := SubscriptionManager SubscriptionManagerTests
DERIVED_DATA := build/DerivedData
# iOS のテストに使うシミュレータ。例: make test-ios SIMULATOR='iPhone 17 Pro'
SIMULATOR := iPhone 17
# 個別のテスト。例: make test TARGET=PaymentScheduleTests
TARGET :=

XCODEBUILD = xcodebuild -project $(PROJECT) -scheme $(SCHEME) -derivedDataPath $(DERIVED_DATA) -quiet
ONLY_TESTING = $(if $(TARGET),-only-testing:SubscriptionManagerTests/$(TARGET))
SWIFT_FORMAT := xcrun swift-format

.DEFAULT_GOAL := help

.PHONY: help format format-check test test-ios build-ios build-release check run install-ios after-merge clean

help: ## コマンド一覧を表示
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'

format: ## コード整形
	$(SWIFT_FORMAT) format --in-place --parallel --recursive $(SOURCES)

format-check: ## 整形漏れと書き方の確認（直さない。CI と同じ）
	$(SWIFT_FORMAT) lint --strict --parallel --recursive $(SOURCES)

test: ## macOS でテスト（個別: make test TARGET=PaymentScheduleTests）
	$(XCODEBUILD) test -destination 'platform=macOS' $(ONLY_TESTING)

test-ios: ## iOS シミュレータでテスト（端末指定: make test-ios SIMULATOR='iPhone 17 Pro'）
	$(XCODEBUILD) test -destination 'platform=iOS Simulator,name=$(SIMULATOR)' $(ONLY_TESTING)

# Intel Mac のシミュレータ用は作らない（ビルドの時間が約半分になる）
build-ios: ## iOS のビルドが通るかの確認（シミュレータは起動しない）
	$(XCODEBUILD) build -destination 'generic/platform=iOS Simulator' ARCHS=arm64

build-release: ## macOS の Release ビルドが通るかの確認
	$(XCODEBUILD) build -configuration Release -destination 'platform=macOS'

check: format-check test build-ios build-release ## CI と同じ確認をまとめて実行

run: ## macOS でアプリを起動（Debug）
	$(XCODEBUILD) build -destination 'platform=macOS'
	open $(DERIVED_DATA)/Build/Products/Debug/SubscriptionManager.app

install-ios: ## つながっている iPhone に Release 版を上書きで入れる（データは残す。端末指定: DEVICE=<UDID>）
	DERIVED_DATA=$(DERIVED_DATA) DEVICE=$(DEVICE) scripts/install_ios.sh

after-merge: ## PR のマージ後: main を最新にし、マージ済みのブランチを消す
	scripts/after_merge.sh

clean: ## ビルド成果物を削除
	$(XCODEBUILD) clean
