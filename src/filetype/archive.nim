import types
import private/util

const
  typeEpub* = newFileType("application/epub+zip", "epub")
  typeZip* = newFileType("application/zip", "zip")
  typeTar* = newFileType("application/x-tar", "tar")
  typeRar* = newFileType("application/vnd.rar", "rar")
  typeGz* = newFileType("application/gzip", "gz")
  typeBz2* = newFileType("application/x-bzip2", "bz2")
  type7z* = newFileType("application/x-7z-compressed", "7z")
  typeXz* = newFileType("application/x-xz", "xz")
  typePdf* = newFileType("application/pdf", "pdf")
  typeExe* = newFileType("application/vnd.microsoft.portable-executable", "exe")
  typeSwf* = newFileType("application/x-shockwave-flash", "swf")
  typeRtf* = newFileType("application/rtf", "rtf")
  typeEot* = newFileType("application/octet-stream", "eot")
  typePs* = newFileType("application/postscript", "ps")
  typeSqlite* = newFileType("application/vnd.sqlite3", "sqlite")
  typeNes* = newFileType("application/x-nintendo-nes-rom", "nes")
  typeCrx* = newFileType("application/x-google-chrome-extension", "crx")
  typeCab* = newFileType("application/vnd.ms-cab-compressed", "cab")
  typeDeb* = newFileType("application/vnd.debian.binary-package", "deb")
  typeAr* = newFileType("application/x-unix-archive", "ar")
  typeZ* = newFileType("application/x-compress", "Z")
  typeLz* = newFileType("application/x-lzip", "lz")
  typeRpm* = newFileType("application/x-rpm", "rpm")
  typeElf* = newFileType("application/x-executable", "elf")
  typeDcm* = newFileType("application/dicom", "dcm")
  typeIso* = newFileType("application/x-iso9660-image", "iso")
  typeMachO* = newFileType("application/x-mach-binary", "macho")
  typeZstd* = newFileType("application/zstd", "zst")
  typeParquet* = newFileType("application/vnd.apache.parquet", "parquet")
  typeLz4* = newFileType("application/x-lz4", "lz4")
  typeLzop* = newFileType("application/x-lzop", "lzop")
  typeCpio* = newFileType("application/x-cpio", "cpio")
  typeQcow2* = newFileType("application/x-qcow2", "qcow2")
  typeVmdk* = newFileType("application/x-vmdk", "vmdk")

  magicNumberGz = @[0x1f'u8, 0x8b, 0x8]
  magicNumberBz2 = @[0x42'u8, 0x5a, 0x68]
  magicNumber7z = @[0x37'u8, 0x7a, 0xbc, 0xaf, 0x27, 0x1c]
  magicNumberPdf = @[0x25'u8, 0x50, 0x44, 0x46]
  magicNumberExe = @[0x4d'u8, 0x5a]
  magicNumberRtf = @[0x7b'u8, 0x5c, 0x72, 0x74, 0x66]
  magicNumberNes = @[0x4e'u8, 0x45, 0x53, 0x1a]
  magicNumberCrx = @[0x43'u8, 0x72, 0x32, 0x34]
  magicNumberPs = @[0x25'u8, 0x21]
  magicNumberXz = @[0xfd'u8, 0x37, 0x7a, 0x58, 0x5a, 0x00]
  magicNumberSqlite = @[0x53'u8, 0x51, 0x4c, 0x69]
  magicNumberDeb = @[0x21'u8, 0x3C, 0x61, 0x72, 0x63, 0x68, 0x3E, 0x0A, 0x64,
      0x65, 0x62, 0x69, 0x61, 0x6E, 0x2D, 0x62, 0x69, 0x6E, 0x61, 0x72, 0x79]
  magicNumberAr = @[0x21'u8, 0x3c, 0x61, 0x72, 0x63, 0x68, 0x3e]
  magicNumberLz = @[0x4c'u8, 0x5a, 0x49, 0x50]
  magicNumberRpm = @[0xed'u8, 0xab, 0xee, 0xdb]
  magicNumberElf = @[0x7f'u8, 0x45, 0x4c, 0x46]
  magicNumberZstd = @[0x28'u8, 0xb5, 0x2f, 0xfd]
  magicNumberParquet = @[0x50'u8, 0x41, 0x52, 0x31]
  magicNumberLz4 = @[0x04'u8, 0x22, 0x4d, 0x18]
  magicNumberLzop = @[0x89'u8, 0x4c, 0x5a, 0x4f, 0x00, 0x0d, 0x0a, 0x1a, 0x0a]
  magicNumberQcow2 = @[0x51'u8, 0x46, 0x49, 0xfb]
  entryEpubMimetype = str2Bytes("mimetypeapplication/epub+zip")

func bytesAtEntry(buf, sub: openArray[byte], off: int): bool =
  if off < 0 or off + sub.len > buf.len:
    return false
  for i in 0..<sub.len:
    if buf[off + i] != sub[i]:
      return false
  return true

generateFunc Gz
generateFunc Bz2
generateFunc "7z"
generateFunc Pdf
generateFunc Exe
generateFunc Rtf
generateFunc Nes
generateFunc Crx
generateFunc Ps
generateFunc Xz
generateFunc Sqlite
generateFunc Deb
generateFunc Ar
generateFunc Lz
generateFunc Rpm
generateFunc Elf
generateFunc Zstd
generateFunc Parquet
generateFunc Lz4
generateFunc Lzop
generateFunc Qcow2

func isEpub*(buf: openArray[byte]): bool =
  ## EPUB is a zip container with `mimetypeapplication/epub+zip` at offset 30.
  ## Must be checked before generic Zip.
  if buf.len <= 59:
    return false
  if not checkMagicNumber(buf, @[0x50'u8, 0x4b, 0x03, 0x04]):
    return false
  return buf.bytesAtEntry(entryEpubMimetype, 30)
generateFileFunc Epub

func isZip*(buf: openArray[byte]): bool =
  if 3 < buf.len:
    return buf[0] == 0x50'u8 and
           buf[1] == 0x4b'u8 and
           buf[2] in @[0x3'u8, 0x5, 0x7] and
           buf[3] in @[0x4'u8, 0x6, 0x8]
generateFileFunc Zip

func isTar*(buf: openArray[byte]): bool =
  return 261 < buf.len and
    buf[257] == 'u'.byte and buf[258] == 's'.byte and
    buf[259] == 't'.byte and buf[260] == 'a'.byte and
    buf[261] == 'r'.byte
generateFileFunc Tar

func isRar*(buf: openArray[byte]): bool =
  return 6 < buf.len and
    buf[0] == 'R'.byte and buf[1] == 'a'.byte and
    buf[2] == 'r'.byte and buf[3] == 0x21'u8 and
    buf[4] == 0x1a and buf[5] == 0x07 and
    (buf[6] == 0x00 or buf[6] == 0x01)
generateFileFunc Rar

func isSwf*(buf: openArray[byte]): bool =
  return 2 < buf.len and
    (buf[0] == 'C'.byte or buf[0] == 'F'.byte) and
    buf[1] == 'W'.byte and buf[2] == 'S'.byte
generateFileFunc Swf

func isCab*(buf: openArray[byte]): bool =
  if buf.len <= 3:
    return false
  if buf[0] == 'M'.byte and buf[1] == 'S'.byte and
      buf[2] == 'C'.byte and buf[3] == 'F'.byte:
    return true
  return buf[0] == 'I'.byte and buf[1] == 'S'.byte and
    buf[2] == 'c'.byte and buf[3] == '('.byte
generateFileFunc Cab

func isZ*(buf: openArray[byte]): bool =
  return 1 < buf.len and
    buf[0] == 0x1f'u8 and
    (buf[1] == 0xa0'u8 or buf[1] == 0x9d'u8)
generateFileFunc Z

func isEot*(buf: openArray[byte]): bool =
  if buf.len <= 35:
    return false
  if buf[34] != 'L'.byte or buf[35] != 'P'.byte:
    return false
  if buf[8] == 0x02'u8 and buf[9] == 0x00 and buf[10] == 0x01:
    return true
  if buf[8] == 0x01'u8 and buf[9] == 0x00 and buf[10] == 0x00:
    return true
  return buf[8] == 0x02'u8 and buf[9] == 0x00 and buf[10] == 0x02
generateFileFunc Eot

func isDcm*(buf: openArray[byte]): bool =
  return 131 < buf.len and
    buf[128] == 'D'.byte and buf[129] == 'I'.byte and
    buf[130] == 'C'.byte and buf[131] == 'M'.byte
generateFileFunc Dcm

func isMachO*(buf: openArray[byte]): bool =
  if buf.len <= 3:
    return false
  if buf[0] == 0xfe'u8 and buf[1] == 0xed and
      buf[2] == 0xfa and buf[3] == 0xce:
    return true
  if buf[0] == 0xfe'u8 and buf[1] == 0xed and
      buf[2] == 0xfa and buf[3] == 0xcf:
    return true
  if buf[0] == 0xbe'u8 and buf[1] == 0xba and
      buf[2] == 0xfe and buf[3] == 0xca:
    return true
  if buf[0] == 0xcf'u8 and buf[1] == 0xfa and
      buf[2] == 0xed and buf[3] == 0xfe:
    return true
  if buf[0] == 0xce'u8 and buf[1] == 0xfa and
      buf[2] == 0xed and buf[3] == 0xfe:
    return true
  return buf[0] == 0xca'u8 and buf[1] == 0xfe and
    buf[2] == 0xba and buf[3] == 0xbe
generateFileFunc MachO

func isCpio*(buf: openArray[byte]): bool =
  return checkMagicNumber(buf, str2Bytes("070701")) or
    checkMagicNumber(buf, str2Bytes("070702")) or
    checkMagicNumber(buf, str2Bytes("070707"))
generateFileFunc Cpio

func isVmdk*(buf: openArray[byte]): bool =
  if checkMagicNumber(buf, str2Bytes("KDMV")):
    return true
  return checkMagicNumber(buf, str2Bytes("# Disk DescriptorFile"))
generateFileFunc Vmdk

const
  archiveMatcher* = @[
    (typeGz, isGz),
    (typeEpub, isEpub),
    (typeZip, isZip),
    (typeBz2, isBz2),
    (type7z, is7z),
    (typePdf, isPdf),
    (typeExe, isExe),
    (typeRtf, isRtf),
    (typeNes, isNes),
    (typeCrx, isCrx),
    (typePs, isPs),
    (typeXz, isXz),
    (typeSqlite, isSqlite),
    (typeDeb, isDeb),
    (typeAr, isAr),
    (typeLz, isLz),
    (typeRpm, isRpm),
    (typeElf, isElf),
    (typeTar, isTar),
    (typeRar, isRar),
    (typeSwf, isSwf),
    (typeCab, isCab),
    (typeZ, isZ),
    (typeZstd, isZstd),
    (typeEot, isEot),
    (typeDcm, isDcm),
    (typeMachO, isMachO),
    (typeParquet, isParquet),
    (typeLz4, isLz4),
    (typeLzop, isLzop),
    (typeCpio, isCpio),
    (typeQcow2, isQcow2),
    (typeVmdk, isVmdk),
  ]

