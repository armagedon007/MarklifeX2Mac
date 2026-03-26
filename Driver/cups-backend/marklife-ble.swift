#!/usr/bin/env xcrun swift

import Foundation

func main() {
    if CommandLine.argc == 1 {
        print(
            "direct marklife-ble://auto \"Marklife X2 BLE\" \"Marklife X2 Label Printer (Bluetooth)\" \"MFG:Marklife;MDL:X2;\""
        )
        exit(0)
    }

    usleep(100000)
    exit(0)
}

main()
