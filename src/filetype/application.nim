## Application / executable container types.
## `apk`, `war` and `jar` are zip containers distinguished by inner entry
## names, like the OOXML handling in `document`.

import types
import private/util

const
  typeWasm* = newFileType("application/wasm", "wasm")
  typeDex* = newFileType("application/vnd.android.dex", "dex")
  typeApk* = newFileType("application/vnd.android.package-archive", "apk")
  typeWar* = newFileType("application/java-archive", "war")
  typeJar* = newFileType("application/java-archive", "jar")

  magicNumberWasm = @[0x00'u8, 0x61, 0x73, 0x6d, 0x01, 0x00, 0x00, 0x00]
  magicNumberDex = str2Bytes("dex\n035\x00")
  markerAndroidManifest = str2Bytes("AndroidManifest.xml")
  markerWebInf = str2Bytes("WEB-INF/")
  markerManifestMf = str2Bytes("META-INF/MANIFEST.MF")

generateFunc Wasm

func isDex*(buf: openArray[byte]): bool =
  return 36 < buf.len and
    checkMagicNumber(buf, magicNumberDex) and buf[36] == 0x70'u8
generateFileFunc Dex

func containsMarker(buf, marker: openArray[byte]): bool =
  if marker.len == 0 or buf.len < marker.len:
    return false
  var i = 0
  while i + marker.len <= buf.len:
    var found = true
    for j in 0..<marker.len:
      if buf[i + j] != marker[j]:
        found = false
        break
    if found:
      return true
    inc(i)
  return false

func isZipContainer(buf: openArray[byte]): bool =
  return 1 < buf.len and buf[0] == 0x50'u8 and buf[1] == 0x4b

func isApk*(buf: openArray[byte]): bool =
  return buf.isZipContainer and buf.containsMarker(markerAndroidManifest)
generateFileFunc Apk

func isWar*(buf: openArray[byte]): bool =
  return buf.isZipContainer and buf.containsMarker(markerWebInf)
generateFileFunc War

func isJar*(buf: openArray[byte]): bool =
  return buf.isZipContainer and buf.containsMarker(markerManifestMf)
generateFileFunc Jar

const
  applicationMatcher* = @[
    (typeWasm, isWasm),
    (typeDex, isDex),
    (typeApk, isApk),
    (typeWar, isWar),
    (typeJar, isJar),
  ]
