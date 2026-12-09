## * https://en.wikipedia.org/wiki/JPEG ff d8 ff
## * https://en.wikipedia.org/wiki/Portable_Network_Graphics 89 50 4e 47 0d 0a 1a 0a
## * https://en.wikipedia.org/wiki/GIF "GIF87a/GIF89a"
## * https://en.wikipedia.org/wiki/BMP_file_format "BM"
## * https://en.wikipedia.org/wiki/JPEG_XR

import types
import private/util

const
  typeJpeg* = newFileType("image/jpeg", "jpg")
  typeJpeg2000* = newFileType("image/jp2", "jp2")
  typePng* = newFileType("image/png", "png")
  typeGif* = newFileType("image/gif", "gif")
  typeWebp* = newFileType("image/webp", "webp")
  typeCr2* = newFileType("image/x-canon-cr2", "cr2")
  typeTiff* = newFileType("image/tiff", "tif")
  typeBmp* = newFileType("image/bmp", "bmp")
  typeJxr* = newFileType("image/vnd.ms-photo", "jxr")
  typePsd* = newFileType("image/vnd.adobe.photoshop", "psd")
  typeIco* = newFileType("image/vnd.microsoft.icon", "ico")
  typeHeif* = newFileType("image/heif", "heif")
  typeDwg* = newFileType("image/vnd.dwg", "dwg")
  typeAvif* = newFileType("image/avif", "avif")
  typeExr* = newFileType("image/x-exr", "exr")
  typeIcns* = newFileType("image/x-icns", "icns")
  typeDds* = newFileType("image/x-dds", "dds")
  typeKtx* = newFileType("image/ktx", "ktx")
  typeFits* = newFileType("image/fits", "fits")
  typeXcf* = newFileType("image/x-xcf", "xcf")
  typeJxl* = newFileType("image/jxl", "jxl")

  magicNumberJpeg = @[0xff'u8, 0xd8, 0xff]
  magicNumberJpeg2000 = @[0x0'u8, 0x0, 0x0, 0xc, 0x6a, 0x50, 0x20, 0x20, 0xd,
      0xa, 0x87, 0xa, 0x0]
  magicNumberPng = @[0x89'u8, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]
  magicNumberGif87a = str2Bytes("GIF87a")
  magicNumberGif89a = str2Bytes("GIF89a")
  magicNumberBmp = str2Bytes("BM")
  magicNumberJxr = @[0x49'u8, 0x49, 0xbc]
  magicNumberPsd = @[0x38'u8, 0x42, 0x50, 0x53]
  magicNumberIco = @[0x00'u8, 0x00, 0x01, 0x00]
  magicNumberDwg = @[0x41'u8, 0x43, 0x31, 0x30]
  magicNumberExr = @[0x76'u8, 0x2f, 0x31, 0x01]
  magicNumberIcns = str2Bytes("icns")
  magicNumberDds = str2Bytes("DDS ")
  magicNumberKtx1 = @[0xab'u8, 0x4b, 0x54, 0x58, 0x20, 0x31, 0x31, 0xbb, 0x0d,
      0x0a, 0x1a, 0x0a]
  magicNumberKtx2 = @[0xab'u8, 0x4b, 0x54, 0x58, 0x20, 0x32, 0x30, 0xbb, 0x0d,
      0x0a, 0x1a, 0x0a]
  magicNumberFits = str2Bytes("SIMPLE  = ")
  magicNumberXcf = str2Bytes("gimp xcf ")

generateFunc Jpeg
generateFunc Jpeg2000
generateFunc Png
generateFunc Bmp
generateFunc Jxr
generateFunc Psd
generateFunc Ico
generateFunc Dwg
generateFunc Exr
generateFunc Icns
generateFunc Dds
generateFunc Fits
generateFunc Xcf

func isKtx*(buf: openArray[byte]): bool =
  return checkMagicNumber(buf, magicNumberKtx1) or
    checkMagicNumber(buf, magicNumberKtx2)
generateFileFunc Ktx

func isJxl*(buf: openArray[byte]): bool =
  if 1 < buf.len and buf[0] == 0xff'u8 and buf[1] == 0x0a:
    return true
  return 11 < buf.len and
    buf[0] == 0x00'u8 and buf[1] == 0x00 and buf[2] == 0x00 and buf[3] == 0x0c and
    buf[4] == 'J'.byte and buf[5] == 'X'.byte and
    buf[6] == 'L'.byte and buf[7] == ' '.byte and
    buf[8] == 0x0d and buf[9] == 0x0a and buf[10] == 0x87 and buf[11] == 0x0a
generateFileFunc Jxl

func isGif*(buf: openArray[byte]): bool =
  checkMagicNumber(buf, magicNumberGif87a) or checkMagicNumber(buf, magicNumberGif89a)
generateFileFunc Gif

func isWebp*(buf: openArray[byte]): bool =
  return 11 < buf.len and
    buf[8..11] == @[0x57'u8, 0x45, 0x42, 0x50]
generateFileFunc Webp

func isCr2AndTiffPrefix(buf: openArray[byte]): bool =
  return (buf[0..3] == @[0x49'u8, 0x49, 0x2a, 0x0]) or
    (buf[0..3] == @[0x4d'u8, 0x4d, 0x0, 0x2a])

func isCr2*(buf: openArray[byte]): bool =
  return 10 < buf.len and
    buf.isCr2AndTiffPrefix and
    buf[8..10] == @[0x43'u8, 0x52, 0x02]
generateFileFunc Cr2

func isTiff*(buf: openArray[byte]): bool =
  return 10 < buf.len and
    buf.isCr2AndTiffPrefix and
    not buf.isCr2
generateFileFunc Tiff

func isIsobmff(buf: openArray[byte]): bool =
  return 11 < buf.len and
    buf[4] == 'f'.byte and buf[5] == 't'.byte and
    buf[6] == 'y'.byte and buf[7] == 'p'.byte

func majorBrandIs(buf: openArray[byte], a, b, c, d: byte): bool =
  return 11 < buf.len and
    buf[8] == a and buf[9] == b and buf[10] == c and buf[11] == d

func compatibleBrandContains(buf: openArray[byte], a, b, c, d: byte): bool =
  if not buf.isIsobmff:
    return false
  let boxSize = (buf[0].int shl 24) or (buf[1].int shl 16) or
    (buf[2].int shl 8) or buf[3].int
  var limit = buf.len
  if 0 < boxSize and boxSize < limit:
    limit = boxSize
  var off = 16
  while off + 3 < limit:
    if buf[off] == a and buf[off + 1] == b and
        buf[off + 2] == c and buf[off + 3] == d:
      return true
    off += 4
  return false

func isHeif*(buf: openArray[byte]): bool =
  if not buf.isIsobmff:
    return false
  if buf.majorBrandIs('h'.byte, 'e'.byte, 'i'.byte, 'c'.byte):
    return true
  if buf.majorBrandIs('m'.byte, 'i'.byte, 'f'.byte, '1'.byte) or
      buf.majorBrandIs('m'.byte, 's'.byte, 'f'.byte, '1'.byte):
    return buf.compatibleBrandContains('h'.byte, 'e'.byte, 'i'.byte, 'c'.byte)
  return false
generateFileFunc Heif

func isAvif*(buf: openArray[byte]): bool =
  if not buf.isIsobmff:
    return false
  if buf.majorBrandIs('a'.byte, 'v'.byte, 'i'.byte, 'f'.byte):
    return true
  if buf.majorBrandIs('m'.byte, 'i'.byte, 'f'.byte, '1'.byte) or
      buf.majorBrandIs('m'.byte, 's'.byte, 'f'.byte, '1'.byte):
    return buf.compatibleBrandContains('a'.byte, 'v'.byte, 'i'.byte, 'f'.byte)
  return false
generateFileFunc Avif

const
  imageMatcher* = @[
    (typeJpeg, isJpeg),
    (typeJpeg2000, isJpeg2000),
    (typePng, isPng),
    (typeGif, isGif),
    (typeWebp, isWebp),
    (typeCr2, isCr2),
    (typeTiff, isTiff),
    (typeBmp, isBmp),
    (typeJxr, isJxr),
    (typePsd, isPsd),
    (typeIco, isIco),
    (typeDwg, isDwg),
    (typeAvif, isAvif),
    (typeExr, isExr),
    (typeHeif, isHeif),
    (typeIcns, isIcns),
    (typeDds, isDds),
    (typeKtx, isKtx),
    (typeFits, isFits),
    (typeXcf, isXcf),
    (typeJxl, isJxl),
  ]

