import std/unittest
import std/os
import std/sequtils

include filetype

const
  testDataDir = "tests"/"testdata"

func sampleFile(ext: string): string =
  return testDataDir/"sample." & ext

suite "allMatchers":
  test "must not be duplicated":
    var items: seq[FileType]
    for matcher in allMatchers:
      for item in matcher:
        items.add(item[0])
    let dep = items.deduplicate()
    check items.len == dep.len

  test "wired matcher counts lock current implementation":
    check imageMatcher.len == 21
    check archiveMatcher.len == 33
    check applicationMatcher.len == 5
    check documentMatcher.len == 9
    check audioMatcher.len == 16
    check fontMatcher.len == 5
    check videoMatcher.len == 10
    var total = 0
    for matcher in allMatchers:
      total += matcher.len
    check total == 99

suite "proc match":
  test "returns empty for empty buffer":
    let buf: seq[byte] = @[]
    check buf.match() == FileType()
    check buf.match().mime.value == ""
    check buf.match().extension == ""

  test "returns empty for short unknown buffer":
    check @[0x00'u8].match() == FileType()
    check @[0x00'u8, 0x01, 0x02].match().mime.value == ""

  test "returns empty for text buffer":
    let buf = @['p'.byte, 'a'.byte, 'c'.byte, 'k'.byte, 'a'.byte, 'g'.byte, 'e'.byte]
    check buf.match() == FileType()

  # image
  test "image: jpeg":
    let buf = @[0xff'u8, 0xd8, 0xff, 0xdb]
    check buf.isJpeg
    check not buf.isPng
    check buf.match() == typeJpeg
    check buf.match().mime.value == "image/jpeg"
    check buf.match().extension == "jpg"

  test "image: jpeg2000":
    let buf = @[0x00'u8, 0x00, 0x00, 0x0c, 0x6a, 0x50, 0x20, 0x20, 0x0d, 0x0a, 0x87, 0x0a, 0x00]
    check buf.isJpeg2000
    check buf.match() == typeJpeg2000
    check buf.match().mime.value == "image/jp2"
    check buf.match().extension == "jp2"

  test "image: png":
    let buf = @[0x89'u8, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]
    check buf.isPng
    check not buf.isJpeg
    check buf.match() == typePng
    check buf.match().extension == "png"

  test "image: gif87a":
    let buf = @['G'.byte, 'I'.byte, 'F'.byte, '8'.byte, '7'.byte, 'a'.byte]
    check buf.isGif
    check buf.match() == typeGif

  test "image: gif89a":
    let buf = @['G'.byte, 'I'.byte, 'F'.byte, '8'.byte, '9'.byte, 'a'.byte]
    check buf.isGif
    check buf.match() == typeGif
    check buf.match().mime.value == "image/gif"
    check buf.match().extension == "gif"

  test "image: webp":
    let buf = @['R'.byte, 'I'.byte, 'F'.byte, 'F'.byte, 0x00'u8, 0x00, 0x00, 0x00,
        'W'.byte, 'E'.byte, 'B'.byte, 'P'.byte]
    check buf.isWebp
    check not buf.isWav
    check not buf.isAvi
    check buf.match() == typeWebp

  test "image: cr2":
    let buf = @[0x49'u8, 0x49, 0x2a, 0x00, 0x10, 0x00, 0x00, 0x00, 0x43, 0x52, 0x02]
    check buf.isCr2
    check not buf.isTiff
    check buf.match() == typeCr2
    check buf.match().extension == "cr2"

  test "image: tiff little-endian":
    let buf = @[0x49'u8, 0x49, 0x2a, 0x00, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]
    check not buf.isCr2
    check buf.isTiff
    check buf.match() == typeTiff
    check buf.match().mime.value == "image/tiff"
    check buf.match().extension == "tif"

  test "image: tiff big-endian":
    let buf = @[0x4d'u8, 0x4d, 0x00, 0x2a, 0x00, 0x00, 0x00, 0x08, 0x00, 0x00, 0x00]
    check buf.isTiff
    check buf.match() == typeTiff

  test "image: bmp":
    let buf = @['B'.byte, 'M'.byte, 0x00'u8, 0x00]
    check buf.isBmp
    check buf.match() == typeBmp

  test "image: jxr":
    let buf = @[0x49'u8, 0x49, 0xbc, 0x00]
    check buf.isJxr
    check buf.match() == typeJxr

  test "image: psd":
    let buf = @[0x38'u8, 0x42, 0x50, 0x53, 0x00]
    check buf.isPsd
    check buf.match() == typePsd

  test "image: ico":
    let buf = @[0x00'u8, 0x00, 0x01, 0x00, 0x00]
    check buf.isIco
    check buf.match() == typeIco

  test "image: dwg":
    let buf = @[0x41'u8, 0x43, 0x31, 0x30, 0x00]
    check buf.isDwg
    check buf.match() == typeDwg

  test "image: heif major brand":
    let buf = @[0x00'u8, 0x00, 0x00, 0x18, 'f'.byte, 't'.byte, 'y'.byte,
        'p'.byte, 'h'.byte, 'e'.byte, 'i'.byte, 'c'.byte, 0x00'u8, 0x00, 0x00,
        0x00, 'h'.byte, 'e'.byte, 'i'.byte, 'c'.byte, 'm'.byte, 'i'.byte,
        'f'.byte, '1'.byte]
    check buf.isHeif
    check not buf.isAvif
    check not buf.isMp4
    check buf.match() == typeHeif
    check buf.match().mime.value == "image/heif"

  test "image: heif mif1 with heic compat":
    let buf = @[0x00'u8, 0x00, 0x00, 0x18, 'f'.byte, 't'.byte, 'y'.byte,
        'p'.byte, 'm'.byte, 'i'.byte, 'f'.byte, '1'.byte, 0x00'u8, 0x00, 0x00,
        0x00, 'h'.byte, 'e'.byte, 'i'.byte, 'c'.byte]
    check buf.isHeif
    check buf.match() == typeHeif

  test "image: avif major brand":
    let buf = @[0x00'u8, 0x00, 0x00, 0x18, 'f'.byte, 't'.byte, 'y'.byte,
        'p'.byte, 'a'.byte, 'v'.byte, 'i'.byte, 'f'.byte, 0x00'u8, 0x00, 0x00,
        0x00, 'a'.byte, 'v'.byte, 'i'.byte, 'f'.byte, 'm'.byte, 'i'.byte,
        'f'.byte, '1'.byte]
    check buf.isAvif
    check not buf.isHeif
    check buf.match() == typeAvif
    check buf.match().mime.value == "image/avif"

  test "image: exr":
    let buf = @[0x76'u8, 0x2f, 0x31, 0x01]
    check buf.isExr
    check buf.match() == typeExr
    check buf.match().extension == "exr"

  test "image: icns":
    let buf = @['i'.byte, 'c'.byte, 'n'.byte, 's'.byte, 0x00'u8]
    check buf.isIcns
    check buf.match() == typeIcns

  test "image: dds":
    let buf = @['D'.byte, 'D'.byte, 'S'.byte, ' '.byte, 0x7c'u8]
    check buf.isDds
    check buf.match() == typeDds

  test "image: ktx1":
    let buf = @[0xab'u8, 0x4b, 0x54, 0x58, 0x20, 0x31, 0x31, 0xbb, 0x0d, 0x0a,
        0x1a, 0x0a]
    check buf.isKtx
    check buf.match() == typeKtx
    check buf.match().mime.value == "image/ktx"

  test "image: ktx2":
    let buf = @[0xab'u8, 0x4b, 0x54, 0x58, 0x20, 0x32, 0x30, 0xbb, 0x0d, 0x0a,
        0x1a, 0x0a]
    check buf.isKtx
    check buf.match() == typeKtx

  test "image: fits":
    let buf = @['S'.byte, 'I'.byte, 'M'.byte, 'P'.byte, 'L'.byte, 'E'.byte,
        ' '.byte, ' '.byte, '='.byte, ' '.byte]
    check buf.isFits
    check buf.match() == typeFits

  test "image: xcf":
    let buf = @['g'.byte, 'i'.byte, 'm'.byte, 'p'.byte, ' '.byte, 'x'.byte,
        'c'.byte, 'f'.byte, ' '.byte]
    check buf.isXcf
    check buf.match() == typeXcf

  test "image: jxl codestream":
    let buf = @[0xff'u8, 0x0a, 0x00, 0x00]
    check buf.isJxl
    check not buf.isJpeg
    check buf.match() == typeJxl

  test "image: jxl container":
    let buf = @[0x00'u8, 0x00, 0x00, 0x0c, 'J'.byte, 'X'.byte, 'L'.byte,
        ' '.byte, 0x0d'u8, 0x0a, 0x87, 0x0a]
    check buf.isJxl
    check not buf.isJpeg2000
    check buf.match() == typeJxl
    check buf.match().mime.value == "image/jxl"

  # archive
  test "archive: gz":
    let buf = @[0x1f'u8, 0x8b, 0x08, 0x00]
    check buf.isGz
    check buf.match() == typeGz

  test "archive: zip":
    for variant in [@[0x50'u8, 0x4b, 0x03, 0x04], @[0x50'u8, 0x4b, 0x05, 0x06],
        @[0x50'u8, 0x4b, 0x07, 0x08]]:
      check variant.isZip
      check variant.match() == typeZip

  test "archive: bz2":
    let buf = @[0x42'u8, 0x5a, 0x68, 0x39]
    check buf.isBz2
    check buf.match() == typeBz2

  test "archive: 7z":
    let buf = @[0x37'u8, 0x7a, 0xbc, 0xaf, 0x27, 0x1c]
    check buf.is7z
    check buf.match() == type7z

  test "archive: pdf":
    let buf = @[0x25'u8, 0x50, 0x44, 0x46, 0x2d]
    check buf.isPdf
    check not buf.isPs
    check buf.match() == typePdf

  test "archive: exe":
    let buf = @[0x4d'u8, 0x5a, 0x90, 0x00]
    check buf.isExe
    check buf.match() == typeExe

  test "archive: rtf":
    let buf = @[0x7b'u8, 0x5c, 0x72, 0x74, 0x66, 0x31]
    check buf.isRtf
    check buf.match() == typeRtf

  test "archive: nes":
    let buf = @[0x4e'u8, 0x45, 0x53, 0x1a, 0x00]
    check buf.isNes
    check buf.match() == typeNes

  test "archive: crx":
    let buf = @[0x43'u8, 0x72, 0x32, 0x34, 0x00]
    check buf.isCrx
    check buf.match() == typeCrx

  test "archive: ps":
    let buf = @[0x25'u8, 0x21, 0x0a]
    check buf.isPs
    check not buf.isPdf
    check buf.match() == typePs

  test "archive: xz":
    let buf = @[0xfd'u8, 0x37, 0x7a, 0x58, 0x5a, 0x00]
    check buf.isXz
    check buf.match() == typeXz

  test "archive: sqlite":
    let buf = @[0x53'u8, 0x51, 0x4c, 0x69, 0x74, 0x65, 0x20, 0x66]
    check buf.isSqlite
    check buf.match() == typeSqlite

  test "archive: deb wins over ar":
    let deb = @[0x21'u8, 0x3c, 0x61, 0x72, 0x63, 0x68, 0x3e, 0x0a, 0x64, 0x65,
        0x62, 0x69, 0x61, 0x6e, 0x2d, 0x62, 0x69, 0x6e, 0x61, 0x72, 0x79]
    check deb.isDeb
    check deb.isAr
    check deb.match() == typeDeb

  test "archive: ar":
    let buf = @[0x21'u8, 0x3c, 0x61, 0x72, 0x63, 0x68, 0x3e, 0x0a]
    check buf.isAr
    check not buf.isDeb
    check buf.match() == typeAr

  test "archive: lz":
    let buf = @[0x4c'u8, 0x5a, 0x49, 0x50, 0x00]
    check buf.isLz
    check buf.match() == typeLz

  test "archive: rpm":
    let buf = @[0xed'u8, 0xab, 0xee, 0xdb, 0x00]
    check buf.isRpm
    check buf.match() == typeRpm

  test "archive: elf":
    let buf = @[0x7f'u8, 0x45, 0x4c, 0x46, 0x02]
    check buf.isElf
    check buf.match() == typeElf

  test "archive: tar":
    var buf = newSeq[byte](266)
    buf[257] = 'u'.byte
    buf[258] = 's'.byte
    buf[259] = 't'.byte
    buf[260] = 'a'.byte
    buf[261] = 'r'.byte
    check buf.isTar
    check buf.match() == typeTar
    check buf.match().mime.value == "application/x-tar"

  test "archive: rar":
    for variant in [@[0x52'u8, 0x61, 0x72, 0x21, 0x1a, 0x07, 0x00],
        @[0x52'u8, 0x61, 0x72, 0x21, 0x1a, 0x07, 0x01]]:
      check variant.isRar
      check variant.match() == typeRar

  test "archive: swf":
    for variant in [@['C'.byte, 'W'.byte, 'S'.byte, 0x09'u8],
        @['F'.byte, 'W'.byte, 'S'.byte, 0x09'u8]]:
      check variant.isSwf
      check variant.match() == typeSwf

  test "archive: cab mscf":
    let buf = @['M'.byte, 'S'.byte, 'C'.byte, 'F'.byte, 0x00'u8]
    check buf.isCab
    check buf.match() == typeCab

  test "archive: cab isc":
    let buf = @['I'.byte, 'S'.byte, 'c'.byte, '('.byte, 0x00'u8]
    check buf.isCab
    check buf.match() == typeCab

  test "archive: compress":
    for variant in [@[0x1f'u8, 0x9d, 0x90], @[0x1f'u8, 0xa0, 0x00]]:
      check variant.isZ
      check variant.match() == typeZ
      check variant.match().extension == "Z"

  test "archive: zstd":
    let buf = @[0x28'u8, 0xb5, 0x2f, 0xfd, 0x00]
    check buf.isZstd
    check buf.match() == typeZstd
    check buf.match().mime.value == "application/zstd"

  test "archive: eot":
    var buf = newSeq[byte](40)
    buf[8] = 0x02
    buf[9] = 0x00
    buf[10] = 0x01
    buf[34] = 'L'.byte
    buf[35] = 'P'.byte
    check buf.isEot
    check buf.match() == typeEot

  test "archive: dcm":
    var buf = newSeq[byte](136)
    buf[128] = 'D'.byte
    buf[129] = 'I'.byte
    buf[130] = 'C'.byte
    buf[131] = 'M'.byte
    check buf.isDcm
    check buf.match() == typeDcm

  test "archive: macho":
    for variant in [@[0xfe'u8, 0xed, 0xfa, 0xce], @[0xfe'u8, 0xed, 0xfa, 0xcf],
        @[0xbe'u8, 0xba, 0xfe, 0xca], @[0xcf'u8, 0xfa, 0xed, 0xfe],
        @[0xce'u8, 0xfa, 0xed, 0xfe], @[0xca'u8, 0xfe, 0xba, 0xbe]]:
      check variant.isMachO
      check variant.match() == typeMachO

  test "archive: parquet":
    let buf = @['P'.byte, 'A'.byte, 'R'.byte, '1'.byte, 0x00'u8]
    check buf.isParquet
    check buf.match() == typeParquet
    check buf.match().mime.value == "application/vnd.apache.parquet"

  test "archive: lzop":
    let buf = @[0x89'u8, 0x4c, 0x5a, 0x4f, 0x00, 0x0d, 0x0a, 0x1a, 0x0a]
    check buf.isLzop
    check not buf.isPng
    check buf.match() == typeLzop

  test "archive: cpio":
    for variant in [@['0'.byte, '7'.byte, '0'.byte, '7'.byte, '0'.byte,
        '1'.byte], @['0'.byte, '7'.byte, '0'.byte, '7'.byte, '0'.byte,
        '2'.byte]]:
      check variant.isCpio
      check variant.match() == typeCpio

  test "archive: qcow2":
    let buf = @[0x51'u8, 0x46, 0x49, 0xfb, 0x00]
    check buf.isQcow2
    check buf.match() == typeQcow2

  test "archive: vmdk descriptor":
    let buf = @['#'.byte, ' '.byte, 'D'.byte, 'i'.byte, 's'.byte, 'k'.byte,
        ' '.byte, 'D'.byte, 'e'.byte, 's'.byte, 'c'.byte, 'r'.byte, 'i'.byte,
        'p'.byte, 't'.byte, 'o'.byte, 'r'.byte, 'F'.byte, 'i'.byte, 'l'.byte,
        'e'.byte]
    check buf.isVmdk
    check not buf.isAmr
    check buf.match() == typeVmdk

  test "archive: vmdk sparse":
    let buf = @['K'.byte, 'D'.byte, 'M'.byte, 'V'.byte, 0x00'u8]
    check buf.isVmdk
    check buf.match() == typeVmdk

  test "archive: epub":
    var buf = newSeq[byte](64)
    buf[0] = 0x50'u8
    buf[1] = 0x4b
    buf[2] = 0x03
    buf[3] = 0x04
    for i, c in "mimetypeapplication/epub+zip":
      buf[30 + i] = c.byte
    check buf.isEpub
    check buf.isZip
    check buf.match() == typeEpub
    check buf.match().mime.value == "application/epub+zip"

  test "archive: lz4":
    let buf = @[0x04'u8, 0x22, 0x4d, 0x18, 0x40]
    check buf.isLz4
    check buf.match() == typeLz4
    check buf.match().mime.value == "application/x-lz4"
    check buf.match().extension == "lz4"

  # audio
  test "audio: midi":
    let buf = @[0x4d'u8, 0x54, 0x68, 0x64, 0x00]
    check buf.isMidi
    check buf.match() == typeMidi

  test "audio: ogg":
    let buf = @[0x4f'u8, 0x67, 0x67, 0x53, 0x00]
    check buf.isOgg
    check buf.match() == typeOgg

  test "audio: flac":
    let buf = @[0x66'u8, 0x4c, 0x61, 0x43, 0x00]
    check buf.isFlac
    check buf.match() == typeFlac

  test "audio: wav":
    let buf = @[0x52'u8, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00, 0x57, 0x41, 0x56, 0x45]
    check buf.isWav
    check not buf.isWebp
    check not buf.isAvi
    check buf.match() == typeWav

  test "audio: amr":
    let buf = @[0x23'u8, 0x21, 0x41, 0x4d, 0x52, 0x0a]
    check buf.isAmr
    check buf.match() == typeAmr

  test "audio: mp3 id3":
    let buf = @[0x49'u8, 0x44, 0x33, 0x04]
    check buf.isMp3
    check buf.match() == typeMp3

  test "audio: mp3 frame":
    let buf = @[0xff'u8, 0xfb, 0x90, 0x00]
    check buf.isMp3
    check buf.match() == typeMp3

  test "audio: aac":
    for buf in [@[0xff'u8, 0xf1, 0x50, 0x80], @[0xff'u8, 0xf9, 0x50, 0x80]]:
      check buf.isAac
      check buf.match() == typeAac

  test "audio: m4a ftyp":
    let buf = @[0x00'u8, 0x00, 0x00, 0x20, 'f'.byte, 't'.byte, 'y'.byte,
        'p'.byte, 'M'.byte, '4'.byte, 'A'.byte, 0x20'u8]
    check buf.isM4a
    check buf.match() == typeM4a
    check buf.match().mime.value == "audio/mp4"
    check buf.match().extension == "m4a"

  test "audio: m4a raw":
    let buf = @['M'.byte, '4'.byte, 'A'.byte, ' '.byte, 0x00'u8]
    check buf.isM4a
    check buf.match() == typeM4a

  test "audio: aiff":
    let buf = @['F'.byte, 'O'.byte, 'R'.byte, 'M'.byte, 0x00'u8, 0x00, 0x00,
        0x00, 'A'.byte, 'I'.byte, 'F'.byte, 'F'.byte]
    check buf.isAiff
    check not buf.isWav
    check buf.match() == typeAiff

  test "audio: opus":
    var buf = newSeq[byte](36)
    buf[0] = 'O'.byte
    buf[1] = 'g'.byte
    buf[2] = 'g'.byte
    buf[3] = 'S'.byte
    for i, c in "OpusHead":
      buf[28 + i] = c.byte
    check buf.isOpus
    check buf.isOgg
    check buf.match() == typeOpus

  test "audio: dff":
    let buf = @['F'.byte, 'R'.byte, 'M'.byte, '8'.byte, 0x00'u8, 0x00, 0x00,
        0x00, 0x00, 0x00, 0x00, 0x00, 'D'.byte, 'S'.byte, 'D'.byte, ' '.byte]
    check buf.isDff
    check not buf.isAiff
    check buf.match() == typeDff

  test "audio: ape":
    let buf = @['M'.byte, 'A'.byte, 'C'.byte, ' '.byte, 0x00'u8]
    check buf.isApe
    check not buf.isM4a
    check buf.match() == typeApe

  test "audio: voc":
    let buf = @['C'.byte, 'r'.byte, 'e'.byte, 'a'.byte, 't'.byte, 'i'.byte,
        'v'.byte, 'e'.byte, ' '.byte, 'V'.byte, 'o'.byte, 'i'.byte, 'c'.byte,
        'e'.byte, ' '.byte, 'F'.byte, 'i'.byte, 'l'.byte, 'e'.byte, 0x1a'u8]
    check buf.isVoc
    check buf.match() == typeVoc

  test "audio: au":
    let buf = @['.'.byte, 's'.byte, 'n'.byte, 'd'.byte, 0x00'u8]
    check buf.isAu
    check buf.match() == typeAu

  test "audio: wavpack":
    let buf = @['w'.byte, 'v'.byte, 'p'.byte, 'k'.byte, 0x00'u8]
    check buf.isWv
    check buf.match() == typeWv

  test "audio: ac3":
    let buf = @[0x0b'u8, 0x77, 0x12, 0x34]
    check buf.isAc3
    check buf.match() == typeAc3

  # application
  test "application: wasm":
    let buf = @[0x00'u8, 0x61, 0x73, 0x6d, 0x01, 0x00, 0x00, 0x00]
    check buf.isWasm
    check buf.match() == typeWasm
    check buf.match().mime.value == "application/wasm"

  test "application: dex":
    var buf = newSeq[byte](40)
    for i, c in "dex\n035\x00":
      buf[i] = c.byte
    buf[36] = 0x70
    check buf.isDex
    check buf.match() == typeDex

  test "application: apk":
    let buf = @[0x50'u8, 0x4b, 0x03, 0x04] & newSeq[byte](26) &
      @['A'.byte, 'n'.byte, 'd'.byte, 'r'.byte, 'o'.byte, 'i'.byte, 'd'.byte,
        'M'.byte, 'a'.byte, 'n'.byte, 'i'.byte, 'f'.byte, 'e'.byte, 's'.byte,
        't'.byte, '.'.byte, 'x'.byte, 'm'.byte, 'l'.byte]
    check buf.isApk
    check not buf.isWar
    check not buf.isJar
    check buf.match() == typeApk

  test "application: war":
    let buf = @[0x50'u8, 0x4b, 0x03, 0x04] & newSeq[byte](60) &
      @['W'.byte, 'E'.byte, 'B'.byte, '-'.byte, 'I'.byte, 'N'.byte, 'F'.byte,
        '/'.byte]
    check buf.isWar
    check buf.match() == typeWar

  test "application: jar":
    let buf = @[0x50'u8, 0x4b, 0x03, 0x04] & newSeq[byte](60) &
      @['M'.byte, 'E'.byte, 'T'.byte, 'A'.byte, '-'.byte, 'I'.byte, 'N'.byte,
        'F'.byte, '/'.byte, 'M'.byte, 'A'.byte, 'N'.byte, 'I'.byte, 'F'.byte,
        'E'.byte, 'S'.byte, 'T'.byte, '.'.byte, 'M'.byte, 'F'.byte]
    check buf.isJar
    check buf.match() == typeJar

  # document
  test "document: doc":
    var buf = newSeq[byte](520)
    buf[0] = 0xd0'u8
    buf[1] = 0xcf
    buf[2] = 0x11
    buf[3] = 0xe0
    buf[512] = 0xec
    buf[513] = 0xa5
    check buf.isDoc
    check not buf.isXls
    check not buf.isPpt
    check buf.match() == typeDoc
    check buf.match().mime.value == "application/msword"

  test "document: xls":
    var buf = newSeq[byte](520)
    buf[0] = 0xd0'u8
    buf[1] = 0xcf
    buf[2] = 0x11
    buf[3] = 0xe0
    buf[512] = 0x09
    buf[513] = 0x08
    check buf.isXls
    check not buf.isDoc
    check buf.match() == typeXls

  test "document: ppt":
    var buf = newSeq[byte](520)
    buf[0] = 0xd0'u8
    buf[1] = 0xcf
    buf[2] = 0x11
    buf[3] = 0xe0
    buf[512] = 0xa0
    buf[513] = 0x46
    check buf.isPpt
    check not buf.isDoc
    check buf.match() == typePpt

  test "document: docx direct entry":
    let buf = @[0x50'u8, 0x4b, 0x03, 0x04] & newSeq[byte](26) &
      @['w'.byte, 'o'.byte, 'r'.byte, 'd'.byte, '/'.byte]
    check buf.isDocx
    check not buf.isXlsx
    check not buf.isPptx
    check buf.match() == typeDocx
    check buf.match().mime.value ==
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document"

  test "document: xlsx direct entry":
    let buf = @[0x50'u8, 0x4b, 0x03, 0x04] & newSeq[byte](26) &
      @['x'.byte, 'l'.byte, '/'.byte]
    check buf.isXlsx
    check buf.match() == typeXlsx

  test "document: pptx direct entry":
    let buf = @[0x50'u8, 0x4b, 0x03, 0x04] & newSeq[byte](26) &
      @['p'.byte, 'p'.byte, 't'.byte, '/'.byte]
    check buf.isPptx
    check buf.match() == typePptx

  test "document: odt":
    var buf = newSeq[byte](38 + 39)
    buf[0] = 'P'.byte
    buf[1] = 'K'.byte
    buf[2] = 0x03
    buf[3] = 0x04
    buf[18] = 39
    buf[22] = 39
    buf[26] = 8
    for i, c in "mimetype":
      buf[30 + i] = c.byte
    for i, c in "application/vnd.oasis.opendocument.text":
      buf[38 + i] = c.byte
    check buf.isOdt
    check not buf.isOds
    check buf.match() == typeOdt
    check buf.match().mime.value == "application/vnd.oasis.opendocument.text"

  test "document: ods":
    var buf = newSeq[byte](38 + 46)
    buf[0] = 'P'.byte
    buf[1] = 'K'.byte
    buf[2] = 0x03
    buf[3] = 0x04
    buf[18] = 46
    buf[22] = 46
    buf[26] = 8
    for i, c in "mimetype":
      buf[30 + i] = c.byte
    for i, c in "application/vnd.oasis.opendocument.spreadsheet":
      buf[38 + i] = c.byte
    check buf.isOds
    check buf.match() == typeOds

  test "document: odp":
    var buf = newSeq[byte](38 + 47)
    buf[0] = 'P'.byte
    buf[1] = 'K'.byte
    buf[2] = 0x03
    buf[3] = 0x04
    buf[18] = 47
    buf[22] = 47
    buf[26] = 8
    for i, c in "mimetype":
      buf[30 + i] = c.byte
    for i, c in "application/vnd.oasis.opendocument.presentation":
      buf[38 + i] = c.byte
    check buf.isOdp
    check buf.match() == typeOdp

  # font
  test "font: woff":
    let buf = @[0x77'u8, 0x4f, 0x46, 0x46, 0x00, 0x01, 0x00, 0x00]
    check buf.isWoff
    check not buf.isWoff2
    check buf.match() == typeWoff

  test "font: woff2":
    let buf = @[0x77'u8, 0x4f, 0x46, 0x32, 0x00, 0x01, 0x00, 0x00]
    check buf.isWoff2
    check not buf.isWoff
    check buf.match() == typeWoff2

  test "font: ttf":
    let buf = @[0x00'u8, 0x01, 0x00, 0x00, 0x00]
    check buf.isTtf
    check buf.match() == typeTtf

  test "font: otf":
    let buf = @[0x4f'u8, 0x54, 0x54, 0x4f, 0x00]
    check buf.isOtf
    check buf.match() == typeOtf

  # video
  test "video: wmv":
    let buf = @[0x30'u8, 0x26, 0xb2, 0x75, 0x8e, 0x66, 0xcf, 0x11, 0xa6, 0xd9]
    check buf.isWmv
    check buf.match() == typeWmv

  test "video: flv":
    let buf = @[0x46'u8, 0x4c, 0x56, 0x01, 0x00]
    check buf.isFlv
    check buf.match() == typeFlv

  test "video: avi":
    let buf = @[0x52'u8, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00, 0x41, 0x56, 0x49, 0x00]
    check buf.isAvi
    check not buf.isWav
    check not buf.isWebp
    check buf.match() == typeAvi

  test "video: mpeg":
    let buf = @[0x00'u8, 0x00, 0x01, 0xba]
    check buf.isMpeg
    check buf.match() == typeMpeg
    check buf.match().extension == "mpg"

  test "video: mpeg rejects out-of-range":
    check not @[0x00'u8, 0x00, 0x01, 0xa0].isMpeg
    check not @[0x00'u8, 0x00, 0x01, 0xc0].isMpeg
    check @[0x00'u8, 0x00, 0x01, 0xb0].isMpeg
    check @[0x00'u8, 0x00, 0x01, 0xbf].isMpeg

  test "video: mp4":
    let buf = @[0x00'u8, 0x00, 0x00, 0x1c, 0x66, 0x74, 0x79, 0x70, 0x69, 0x73, 0x6f, 0x6d]
    check buf.isMp4
    check buf.match() == typeMp4

  test "video: m4v":
    let buf = @[0x00'u8, 0x00, 0x00, 0x18, 'f'.byte, 't'.byte, 'y'.byte,
        'p'.byte, 'M'.byte, '4'.byte, 'V'.byte, 0x20'u8]
    check buf.isM4v
    check not buf.isMp4
    check buf.match() == typeM4v

  test "video: mkv":
    let buf = @[0x1a'u8, 0x45, 0xdf, 0xa3, 0x00, 0x00, 0x00, 0x00, 0x42, 0x82,
        'm'.byte, 'a'.byte, 't'.byte, 'r'.byte, 'o'.byte, 's'.byte, 'k'.byte,
        'a'.byte]
    check buf.isMkv
    check not buf.isWebm
    check buf.match() == typeMkv

  test "video: webm":
    let buf = @[0x1a'u8, 0x45, 0xdf, 0xa3, 0x00, 0x00, 0x00, 0x00, 0x42, 0x82,
        'w'.byte, 'e'.byte, 'b'.byte, 'm'.byte]
    check buf.isWebm
    check not buf.isMkv
    check buf.match() == typeWebm

  test "video: mov ftyp":
    let buf = @[0x00'u8, 0x00, 0x00, 0x14, 'f'.byte, 't'.byte, 'y'.byte,
        'p'.byte, 'q'.byte, 't'.byte, 0x20'u8, 0x20, 0x00, 0x00, 0x00, 0x00]
    check buf.isMov
    check not buf.isMp4
    check buf.match() == typeMov

  test "video: 3gp":
    let buf = @[0x00'u8, 0x00, 0x00, 0x18, 'f'.byte, 't'.byte, 'y'.byte,
        'p'.byte, '3'.byte, 'g'.byte, 'p'.byte, '4'.byte]
    check buf.is3gp
    check not buf.isMp4
    check buf.match() == type3gp
    check buf.match().mime.value == "video/3gpp"

suite "proc matchFile":
  # image
  test "image: jpg":
    check matchFile(sampleFile("jpg")).mime.value == "image/jpeg"
    check matchFile(sampleFile("jpg")).extension == "jpg"
  test "image: jpeg":
    check matchFile(sampleFile("jpeg")).mime.value == "image/jpeg"
    check matchFile(sampleFile("jpeg")).extension == "jpg"
  test "image: jp2":
    check matchFile(sampleFile("jp2")).mime.value == "image/jp2"
    check matchFile(sampleFile("jp2")).extension == "jp2"
  test "image: png":
    check matchFile(sampleFile("png")).mime.value == "image/png"
    check matchFile(sampleFile("png")).extension == "png"
  test "image: gif":
    check matchFile(sampleFile("gif")).mime.value == "image/gif"
    check matchFile(sampleFile("gif")).extension == "gif"
  test "image: webp":
    check matchFile(sampleFile("webp")).mime.value == "image/webp"
    check matchFile(sampleFile("webp")).extension == "webp"
  test "image: cr2":
    check matchFile(sampleFile("cr2")).mime.value == "image/x-canon-cr2"
    check matchFile(sampleFile("cr2")).extension == "cr2"
  test "image: tiff":
    check matchFile(sampleFile("tiff")).mime.value == "image/tiff"
    check matchFile(sampleFile("tiff")).extension == "tif"
  test "image: bmp":
    check matchFile(sampleFile("bmp")).mime.value == "image/bmp"
    check matchFile(sampleFile("bmp")).extension == "bmp"
  test "image: jxr":
    check matchFile(sampleFile("jxr")).mime.value == "image/vnd.ms-photo"
    check matchFile(sampleFile("jxr")).extension == "jxr"
  test "image: psd":
    check matchFile(sampleFile("psd")).mime.value == "image/vnd.adobe.photoshop"
    check matchFile(sampleFile("psd")).extension == "psd"
  test "image: ico":
    check matchFile(sampleFile("ico")).mime.value == "image/vnd.microsoft.icon"
    check matchFile(sampleFile("ico")).extension == "ico"
  test "image: dwg":
    check matchFile(sampleFile("dwg")).mime.value == "image/vnd.dwg"
    check matchFile(sampleFile("dwg")).extension == "dwg"
  test "image: icns":
    check matchFile(sampleFile("icns")).mime.value == "image/x-icns"
    check matchFile(sampleFile("icns")).extension == "icns"
  test "image: dds":
    check matchFile(sampleFile("dds")).mime.value == "image/x-dds"
    check matchFile(sampleFile("dds")).extension == "dds"
  test "image: ktx":
    check matchFile(sampleFile("ktx")).mime.value == "image/ktx"
    check matchFile(sampleFile("ktx")).extension == "ktx"
  test "image: fits":
    check matchFile(sampleFile("fits")).mime.value == "image/fits"
    check matchFile(sampleFile("fits")).extension == "fits"
  test "image: xcf":
    check matchFile(sampleFile("xcf")).mime.value == "image/x-xcf"
    check matchFile(sampleFile("xcf")).extension == "xcf"
  test "image: jxl":
    check matchFile(sampleFile("jxl")).mime.value == "image/jxl"
    check matchFile(sampleFile("jxl")).extension == "jxl"
  test "image: heif":
    check matchFile(sampleFile("heif")).mime.value == "image/heif"
    check matchFile(sampleFile("heif")).extension == "heif"
  test "image: avif":
    check matchFile(sampleFile("avif")).mime.value == "image/avif"
    check matchFile(sampleFile("avif")).extension == "avif"
  test "image: exr":
    check matchFile(sampleFile("exr")).mime.value == "image/x-exr"
    check matchFile(sampleFile("exr")).extension == "exr"

  # archive
  test "archive: gzip":
    check matchFile(sampleFile("gz")).mime.value == "application/gzip"
    check matchFile(sampleFile("gz")).extension == "gz"
  test "archive: zip":
    check matchFile(sampleFile("zip")).mime.value == "application/zip"
    check matchFile(sampleFile("zip")).extension == "zip"
  test "archive: bzip2":
    check matchFile(sampleFile("bz2")).mime.value == "application/x-bzip2"
    check matchFile(sampleFile("bz2")).extension == "bz2"
  test "archive: 7z":
    check matchFile(sampleFile("7z")).mime.value == "application/x-7z-compressed"
    check matchFile(sampleFile("7z")).extension == "7z"
  test "archive: pdf":
    check matchFile(sampleFile("pdf")).mime.value == "application/pdf"
    check matchFile(sampleFile("pdf")).extension == "pdf"
  test "archive: exe":
    check matchFile(sampleFile("exe")).mime.value == "application/vnd.microsoft.portable-executable"
    check matchFile(sampleFile("exe")).extension == "exe"
  test "archive: rtf":
    check matchFile(sampleFile("rtf")).mime.value == "application/rtf"
    check matchFile(sampleFile("rtf")).extension == "rtf"
  test "archive: nes":
    check matchFile(sampleFile("nes")).mime.value == "application/x-nintendo-nes-rom"
    check matchFile(sampleFile("nes")).extension == "nes"
  test "archive: crx":
    check matchFile(sampleFile("crx")).mime.value == "application/x-google-chrome-extension"
    check matchFile(sampleFile("crx")).extension == "crx"
  test "archive: ps":
    check matchFile(sampleFile("ps")).mime.value == "application/postscript"
    check matchFile(sampleFile("ps")).extension == "ps"
  test "archive: xz":
    check matchFile(sampleFile("xz")).mime.value == "application/x-xz"
    check matchFile(sampleFile("xz")).extension == "xz"
  test "archive: sqlite":
    check matchFile(sampleFile("sqlite")).mime.value == "application/vnd.sqlite3"
    check matchFile(sampleFile("sqlite")).extension == "sqlite"
  test "archive: deb":
    check matchFile(sampleFile("deb")).mime.value == "application/vnd.debian.binary-package"
    check matchFile(sampleFile("deb")).extension == "deb"
  test "archive: ar":
    check matchFile(sampleFile("ar")).mime.value == "application/x-unix-archive"
    check matchFile(sampleFile("ar")).extension == "ar"
  test "archive: lz":
    check matchFile(sampleFile("lz")).mime.value == "application/x-lzip"
    check matchFile(sampleFile("lz")).extension == "lz"
  test "archive: rpm":
    check matchFile(sampleFile("rpm")).mime.value == "application/x-rpm"
    check matchFile(sampleFile("rpm")).extension == "rpm"
  test "archive: elf":
    check matchFile(sampleFile("elf")).mime.value == "application/x-executable"
    check matchFile(sampleFile("elf")).extension == "elf"
  test "archive: tar":
    check matchFile(sampleFile("tar")).mime.value == "application/x-tar"
    check matchFile(sampleFile("tar")).extension == "tar"
  test "archive: rar":
    check matchFile(sampleFile("rar")).mime.value == "application/vnd.rar"
    check matchFile(sampleFile("rar")).extension == "rar"
  test "archive: swf":
    check matchFile(sampleFile("swf")).mime.value == "application/x-shockwave-flash"
    check matchFile(sampleFile("swf")).extension == "swf"
  test "archive: cab":
    check matchFile(sampleFile("cab")).mime.value == "application/vnd.ms-cab-compressed"
    check matchFile(sampleFile("cab")).extension == "cab"
  test "archive: compress":
    check matchFile(sampleFile("Z")).mime.value == "application/x-compress"
    check matchFile(sampleFile("Z")).extension == "Z"
  test "archive: zstd":
    check matchFile(sampleFile("zst")).mime.value == "application/zstd"
    check matchFile(sampleFile("zst")).extension == "zst"
  test "archive: eot":
    check matchFile(sampleFile("eot")).mime.value == "application/octet-stream"
    check matchFile(sampleFile("eot")).extension == "eot"
  test "archive: dcm":
    check matchFile(sampleFile("dcm")).mime.value == "application/dicom"
    check matchFile(sampleFile("dcm")).extension == "dcm"
  test "archive: macho":
    check matchFile(sampleFile("macho")).mime.value == "application/x-mach-binary"
    check matchFile(sampleFile("macho")).extension == "macho"
  test "archive: parquet":
    check matchFile(sampleFile("parquet")).mime.value == "application/vnd.apache.parquet"
    check matchFile(sampleFile("parquet")).extension == "parquet"
  test "archive: lz4":
    check matchFile(sampleFile("lz4")).mime.value == "application/x-lz4"
    check matchFile(sampleFile("lz4")).extension == "lz4"
  test "archive: lzop":
    check matchFile(sampleFile("lzop")).mime.value == "application/x-lzop"
    check matchFile(sampleFile("lzop")).extension == "lzop"
  test "archive: cpio":
    check matchFile(sampleFile("cpio")).mime.value == "application/x-cpio"
    check matchFile(sampleFile("cpio")).extension == "cpio"
  test "archive: epub":
    check matchFile(sampleFile("epub")).mime.value == "application/epub+zip"
    check matchFile(sampleFile("epub")).extension == "epub"
  test "archive: qcow2":
    check matchFile(sampleFile("qcow2")).mime.value == "application/x-qcow2"
    check matchFile(sampleFile("qcow2")).extension == "qcow2"
  test "archive: vmdk":
    check matchFile(sampleFile("vmdk")).mime.value == "application/x-vmdk"
    check matchFile(sampleFile("vmdk")).extension == "vmdk"

  # audio
  test "audio: midi":
    check matchFile(sampleFile("mid")).mime.value == "audio/midi"
    check matchFile(sampleFile("mid")).extension == "mid"
  test "audio: ogg":
    check matchFile(sampleFile("ogg")).mime.value == "audio/ogg"
    check matchFile(sampleFile("ogg")).extension == "ogg"
  test "audio: flac":
    check matchFile(sampleFile("flac")).mime.value == "audio/x-flac"
    check matchFile(sampleFile("flac")).extension == "flac"
  test "audio: wav":
    check matchFile(sampleFile("wav")).mime.value == "audio/x-wav"
    check matchFile(sampleFile("wav")).extension == "wav"
  test "audio: amr":
    check matchFile(sampleFile("amr")).mime.value == "audio/amr"
    check matchFile(sampleFile("amr")).extension == "amr"
  test "audio: mp3":
    check matchFile(sampleFile("mp3")).mime.value == "audio/mpeg"
    check matchFile(sampleFile("mp3")).extension == "mp3"
  test "audio: aac":
    check matchFile(sampleFile("aac")).mime.value == "audio/aac"
    check matchFile(sampleFile("aac")).extension == "aac"
  test "audio: m4a":
    check matchFile(sampleFile("m4a")).mime.value == "audio/mp4"
    check matchFile(sampleFile("m4a")).extension == "m4a"
  test "audio: aiff":
    check matchFile(sampleFile("aiff")).mime.value == "audio/x-aiff"
    check matchFile(sampleFile("aiff")).extension == "aiff"
  test "audio: opus":
    check matchFile(sampleFile("opus")).mime.value == "audio/opus"
    check matchFile(sampleFile("opus")).extension == "opus"
  test "audio: dff":
    check matchFile(sampleFile("dff")).mime.value == "audio/x-dff"
    check matchFile(sampleFile("dff")).extension == "dff"
  test "audio: ape":
    check matchFile(sampleFile("ape")).mime.value == "audio/ape"
    check matchFile(sampleFile("ape")).extension == "ape"
  test "audio: voc":
    check matchFile(sampleFile("voc")).mime.value == "audio/x-voc"
    check matchFile(sampleFile("voc")).extension == "voc"
  test "audio: au":
    check matchFile(sampleFile("au")).mime.value == "audio/basic"
    check matchFile(sampleFile("au")).extension == "au"
  test "audio: wavpack":
    check matchFile(sampleFile("wv")).mime.value == "audio/x-wavpack"
    check matchFile(sampleFile("wv")).extension == "wv"
  test "audio: ac3":
    check matchFile(sampleFile("ac3")).mime.value == "audio/ac3"
    check matchFile(sampleFile("ac3")).extension == "ac3"

  # font
  test "font: woff":
    check matchFile(sampleFile("woff")).mime.value == "application/font-woff"
    check matchFile(sampleFile("woff")).extension == "woff"
  test "font: woff2":
    check matchFile(sampleFile("woff2")).mime.value == "application/font-woff"
    check matchFile(sampleFile("woff2")).extension == "woff2"
  test "font: ttf fixture":
    check matchFile(sampleFile("ttf")).mime.value == "application/font-sfnt"
    check matchFile(sampleFile("ttf")).extension == "ttf"
  test "font: otf":
    check matchFile(sampleFile("otf")).mime.value == "application/font-sfnt"
    check matchFile(sampleFile("otf")).extension == "otf"
  test "font: bdf":
    check matchFile(sampleFile("bdf")).mime.value == "application/x-font-bdf"
    check matchFile(sampleFile("bdf")).extension == "bdf"
  test "font: system ttf still matches when present":
    let path = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
    if fileExists(path):
      check matchFile(path).mime.value == "application/font-sfnt"

  # video
  test "video: wmv":
    check matchFile(sampleFile("wmv")).mime.value == "video/x-ms-wmv"
    check matchFile(sampleFile("wmv")).extension == "wmv"
  test "video: flv":
    check matchFile(sampleFile("flv")).mime.value == "video/x-flv"
    check matchFile(sampleFile("flv")).extension == "flv"
  test "video: avi":
    check matchFile(sampleFile("avi")).mime.value == "video/x-msvideo"
    check matchFile(sampleFile("avi")).extension == "avi"
  test "video: mpeg":
    check matchFile(sampleFile("mpeg")).mime.value == "video/mpeg"
    check matchFile(sampleFile("mpeg")).extension == "mpg"
  test "video: mp4":
    check matchFile(sampleFile("mp4")).mime.value == "video/mp4"
    check matchFile(sampleFile("mp4")).extension == "mp4"
  test "video: m4v":
    check matchFile(sampleFile("m4v")).mime.value == "video/x-m4v"
    check matchFile(sampleFile("m4v")).extension == "m4v"
  test "video: mkv":
    check matchFile(sampleFile("mkv")).mime.value == "video/x-matroska"
    check matchFile(sampleFile("mkv")).extension == "mkv"
  test "video: webm":
    check matchFile(sampleFile("webm")).mime.value == "video/webm"
    check matchFile(sampleFile("webm")).extension == "webm"
  test "video: mov":
    check matchFile(sampleFile("mov")).mime.value == "video/quicktime"
    check matchFile(sampleFile("mov")).extension == "mov"
  test "video: 3gp":
    check matchFile(sampleFile("3gp")).mime.value == "video/3gpp"
    check matchFile(sampleFile("3gp")).extension == "3gp"

  # document
  test "document: doc":
    check matchFile(sampleFile("doc")).mime.value == "application/msword"
    check matchFile(sampleFile("doc")).extension == "doc"
  test "document: docx":
    check matchFile(sampleFile("docx")).mime.value ==
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
    check matchFile(sampleFile("docx")).extension == "docx"
  test "document: xls":
    check matchFile(sampleFile("xls")).mime.value == "application/vnd.ms-excel"
    check matchFile(sampleFile("xls")).extension == "xls"
  test "document: xlsx":
    check matchFile(sampleFile("xlsx")).mime.value ==
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    check matchFile(sampleFile("xlsx")).extension == "xlsx"
  test "document: ppt":
    check matchFile(sampleFile("ppt")).mime.value == "application/vnd.ms-powerpoint"
    check matchFile(sampleFile("ppt")).extension == "ppt"
  test "document: pptx":
    check matchFile(sampleFile("pptx")).mime.value ==
      "application/vnd.openxmlformats-officedocument.presentationml.presentation"
    check matchFile(sampleFile("pptx")).extension == "pptx"
  test "document: odt":
    check matchFile(sampleFile("odt")).mime.value == "application/vnd.oasis.opendocument.text"
    check matchFile(sampleFile("odt")).extension == "odt"
  test "document: ods":
    check matchFile(sampleFile("ods")).mime.value ==
      "application/vnd.oasis.opendocument.spreadsheet"
    check matchFile(sampleFile("ods")).extension == "ods"
  test "document: odp":
    check matchFile(sampleFile("odp")).mime.value ==
      "application/vnd.oasis.opendocument.presentation"
    check matchFile(sampleFile("odp")).extension == "odp"

  # application
  test "application: wasm":
    check matchFile(sampleFile("wasm")).mime.value == "application/wasm"
    check matchFile(sampleFile("wasm")).extension == "wasm"
  test "application: dex":
    check matchFile(sampleFile("dex")).mime.value == "application/vnd.android.dex"
    check matchFile(sampleFile("dex")).extension == "dex"
  test "application: apk":
    check matchFile(sampleFile("apk")).mime.value ==
      "application/vnd.android.package-archive"
    check matchFile(sampleFile("apk")).extension == "apk"
  test "application: war":
    check matchFile(sampleFile("war")).mime.value == "application/java-archive"
    check matchFile(sampleFile("war")).extension == "war"
  test "application: jar":
    check matchFile(sampleFile("jar")).mime.value == "application/java-archive"
    check matchFile(sampleFile("jar")).extension == "jar"

  # others
  test "returns empty when a file doesn't exist":
    check matchFile("hello.world").mime.value == ""
    check matchFile("hello.world") == FileType()
  test "returns empty for plain text files":
    check matchFile(sampleFile("go")) == FileType()
    check matchFile(sampleFile("nim")) == FileType()

suite "proc isXXXFile":
  # image
  test "image: jpg": check isJpegFile(sampleFile("jpeg"))
  test "image: jp2": check isJpeg2000File(sampleFile("jp2"))
  test "image: png": check isPngFile(sampleFile("png"))
  test "image: gif": check isGifFile(sampleFile("gif"))
  test "image: webp": check isWebpFile(sampleFile("webp"))
  test "image: cr2": check isCr2File(sampleFile("cr2"))
  test "image: tiff": check isTiffFile(sampleFile("tiff"))
  test "image: bmp": check isBmpFile(sampleFile("bmp"))
  test "image: jxr": check isJxrFile(sampleFile("jxr"))
  test "image: psd": check isPsdFile(sampleFile("psd"))
  test "image: ico": check isIcoFile(sampleFile("ico"))
  test "image: dwg": check isDwgFile(sampleFile("dwg"))
  test "image: heif": check isHeifFile(sampleFile("heif"))
  test "image: avif": check isAvifFile(sampleFile("avif"))
  test "image: exr": check isExrFile(sampleFile("exr"))
  test "image: icns": check isIcnsFile(sampleFile("icns"))
  test "image: dds": check isDdsFile(sampleFile("dds"))
  test "image: ktx": check isKtxFile(sampleFile("ktx"))
  test "image: fits": check isFitsFile(sampleFile("fits"))
  test "image: xcf": check isXcfFile(sampleFile("xcf"))
  test "image: jxl": check isJxlFile(sampleFile("jxl"))
  test "image: negative": check not isPngFile(sampleFile("jpeg"))

  # archive
  test "archive: gzip": check isGzFile(sampleFile("gz"))
  test "archive: zip": check isZipFile(sampleFile("zip"))
  test "archive: bzip2": check isBz2File(sampleFile("bz2"))
  test "archive: 7z": check is7zFile(sampleFile("7z"))
  test "archive: pdf": check isPdfFile(sampleFile("pdf"))
  test "archive: exe": check isExeFile(sampleFile("exe"))
  test "archive: rtf": check isRtfFile(sampleFile("rtf"))
  test "archive: nes": check isNesFile(sampleFile("nes"))
  test "archive: crx": check isCrxFile(sampleFile("crx"))
  test "archive: ps": check isPsFile(sampleFile("ps"))
  test "archive: xz": check isXzFile(sampleFile("xz"))
  test "archive: sqlite": check isSqliteFile(sampleFile("sqlite"))
  test "archive: deb": check isDebFile(sampleFile("deb"))
  test "archive: ar": check isArFile(sampleFile("ar"))
  test "archive: lz": check isLzFile(sampleFile("lz"))
  test "archive: rpm": check isRpmFile(sampleFile("rpm"))
  test "archive: elf": check isElfFile(sampleFile("elf"))
  test "archive: tar": check isTarFile(sampleFile("tar"))
  test "archive: rar": check isRarFile(sampleFile("rar"))
  test "archive: swf": check isSwfFile(sampleFile("swf"))
  test "archive: cab": check isCabFile(sampleFile("cab"))
  test "archive: compress": check isZFile(sampleFile("Z"))
  test "archive: zstd": check isZstdFile(sampleFile("zst"))
  test "archive: eot": check isEotFile(sampleFile("eot"))
  test "archive: dcm": check isDcmFile(sampleFile("dcm"))
  test "archive: macho": check isMachOFile(sampleFile("macho"))
  test "archive: parquet": check isParquetFile(sampleFile("parquet"))
  test "archive: lz4": check isLz4File(sampleFile("lz4"))
  test "archive: lzop": check isLzopFile(sampleFile("lzop"))
  test "archive: cpio": check isCpioFile(sampleFile("cpio"))
  test "archive: epub": check isEpubFile(sampleFile("epub"))
  test "archive: qcow2": check isQcow2File(sampleFile("qcow2"))
  test "archive: vmdk": check isVmdkFile(sampleFile("vmdk"))
  test "archive: negative": check not isZipFile(sampleFile("gz"))

  # application
  test "application: wasm": check isWasmFile(sampleFile("wasm"))
  test "application: dex": check isDexFile(sampleFile("dex"))
  test "application: apk": check isApkFile(sampleFile("apk"))
  test "application: war": check isWarFile(sampleFile("war"))
  test "application: jar": check isJarFile(sampleFile("jar"))
  test "application: negative": check not isApkFile(sampleFile("zip"))

  # audio
  test "audio: midi": check isMidiFile(sampleFile("mid"))
  test "audio: ogg": check isOggFile(sampleFile("ogg"))
  test "audio: flac": check isFlacFile(sampleFile("flac"))
  test "audio: wav": check isWavFile(sampleFile("wav"))
  test "audio: amr": check isAmrFile(sampleFile("amr"))
  test "audio: mp3": check isMp3File(sampleFile("mp3"))
  test "audio: aac": check isAacFile(sampleFile("aac"))
  test "audio: m4a": check isM4aFile(sampleFile("m4a"))
  test "audio: aiff": check isAiffFile(sampleFile("aiff"))
  test "audio: opus": check isOpusFile(sampleFile("opus"))
  test "audio: dff": check isDffFile(sampleFile("dff"))
  test "audio: ape": check isApeFile(sampleFile("ape"))
  test "audio: voc": check isVocFile(sampleFile("voc"))
  test "audio: au": check isAuFile(sampleFile("au"))
  test "audio: wavpack": check isWvFile(sampleFile("wv"))
  test "audio: ac3": check isAc3File(sampleFile("ac3"))
  test "audio: negative": check not isWavFile(sampleFile("mp3"))

  # document
  test "document: doc": check isDocFile(sampleFile("doc"))
  test "document: docx": check isDocxFile(sampleFile("docx"))
  test "document: xls": check isXlsFile(sampleFile("xls"))
  test "document: xlsx": check isXlsxFile(sampleFile("xlsx"))
  test "document: ppt": check isPptFile(sampleFile("ppt"))
  test "document: pptx": check isPptxFile(sampleFile("pptx"))
  test "document: odt": check isOdtFile(sampleFile("odt"))
  test "document: ods": check isOdsFile(sampleFile("ods"))
  test "document: odp": check isOdpFile(sampleFile("odp"))
  test "document: negative": check not isDocxFile(sampleFile("zip"))

  # font
  test "font: woff": check isWoffFile(sampleFile("woff"))
  test "font: woff2": check isWoff2File(sampleFile("woff2"))
  test "font: ttf": check isTtfFile(sampleFile("ttf"))
  test "font: otf": check isOtfFile(sampleFile("otf"))
  test "font: bdf": check isBdfFile(sampleFile("bdf"))
  test "font: negative": check not isWoffFile(sampleFile("woff2"))

  # video
  test "video: wmv": check isWmvFile(sampleFile("wmv"))
  test "video: flv": check isFlvFile(sampleFile("flv"))
  test "video: avi": check isAviFile(sampleFile("avi"))
  test "video: mpeg": check isMpegFile(sampleFile("mpeg"))
  test "video: mp4": check isMp4File(sampleFile("mp4"))
  test "video: m4v": check isM4vFile(sampleFile("m4v"))
  test "video: mkv": check isMkvFile(sampleFile("mkv"))
  test "video: webm": check isWebmFile(sampleFile("webm"))
  test "video: mov": check isMovFile(sampleFile("mov"))
  test "video: 3gp": check is3gpFile(sampleFile("3gp"))
  test "video: negative": check not isMp4File(sampleFile("avi"))
