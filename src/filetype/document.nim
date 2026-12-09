## Document types (OLE compound documents, OOXML and ODF zip containers).
## Ported from https://github.com/h2non/filetype matchers/document.go.

import types
import private/util

const
  typeDoc* = newFileType("application/msword", "doc")
  typeDocx* = newFileType(
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document", "docx")
  typeXls* = newFileType("application/vnd.ms-excel", "xls")
  typeXlsx* = newFileType(
    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "xlsx")
  typePpt* = newFileType("application/vnd.ms-powerpoint", "ppt")
  typePptx* = newFileType(
    "application/vnd.openxmlformats-officedocument.presentationml.presentation", "pptx")
  typeOdp* = newFileType("application/vnd.oasis.opendocument.presentation", "odp")
  typeOds* = newFileType("application/vnd.oasis.opendocument.spreadsheet", "ods")
  typeOdt* = newFileType("application/vnd.oasis.opendocument.text", "odt")

  magicNumberOle = @[0xd0'u8, 0xcf, 0x11, 0xe0]
  zipLocalHeader = @[0x50'u8, 0x4b, 0x03, 0x04]
  entryWord = str2Bytes("word/")
  entryPpt = str2Bytes("ppt/")
  entryXl = str2Bytes("xl/")
  entryContentTypes = str2Bytes("[Content_Types].xml")
  entryRelsFile = str2Bytes("_rels/.rels")
  entryDocProps = str2Bytes("docProps")
  entryRelsDir = str2Bytes("_rels")
  entryMimetype = str2Bytes("mimetype")
  mimeOdp = str2Bytes("application/vnd.oasis.opendocument.presentation")
  mimeOds = str2Bytes("application/vnd.oasis.opendocument.spreadsheet")
  mimeOdt = str2Bytes("application/vnd.oasis.opendocument.text")

func isDoc*(buf: openArray[byte]): bool =
  if 513 < buf.len:
    return checkMagicNumber(buf, magicNumberOle) and
      buf[512] == 0xec'u8 and buf[513] == 0xa5
  return checkMagicNumber(buf, magicNumberOle)
generateFileFunc Doc

func isXls*(buf: openArray[byte]): bool =
  if 513 < buf.len and checkMagicNumber(buf, magicNumberOle):
    if buf[512] == 0x09'u8 and buf[513] == 0x08:
      return true
    return buf[512] == 0xfd'u8 and buf[513] == 0xff
  return false
generateFileFunc Xls

func isPpt*(buf: openArray[byte]): bool =
  if 513 < buf.len:
    return checkMagicNumber(buf, magicNumberOle) and
      buf[512] == 0xa0'u8 and buf[513] == 0x46
  return checkMagicNumber(buf, magicNumberOle)
generateFileFunc Ppt

func bytesAt(buf, sub: openArray[byte], off: int): bool =
  if off < 0 or off + sub.len > buf.len:
    return false
  for i in 0..<sub.len:
    if buf[off + i] != sub[i]:
      return false
  return true

func findZipHeader(buf: openArray[byte], start, maxRange: int): int =
  ## Absolute offset of the next zip local file header at or after `start`, or -1.
  var limit = start + maxRange
  if limit > buf.len - 4:
    limit = buf.len - 4
  var i = start
  while i <= limit:
    if buf[i] == 0x50'u8 and buf[i + 1] == 0x4b and
        buf[i + 2] == 0x03 and buf[i + 3] == 0x04:
      return i
    inc(i)
  return -1

type ooxmlKind = enum
  ooxNone, ooxDocx, ooxXlsx, ooxPptx, ooxGeneric

func checkEntry(buf: openArray[byte], off: int): tuple[kind: ooxmlKind, found: bool] =
  if buf.bytesAt(entryWord, off):
    return (ooxDocx, true)
  if buf.bytesAt(entryPpt, off):
    return (ooxPptx, true)
  if buf.bytesAt(entryXl, off):
    return (ooxXlsx, true)
  return (ooxNone, false)

func matchOoxml(buf: openArray[byte]): tuple[kind: ooxmlKind, found: bool] =
  if not buf.bytesAt(zipLocalHeader, 0):
    return (ooxNone, false)
  let (kind0, found0) = buf.checkEntry(0x1e)
  if found0:
    return (kind0, true)
  if not buf.bytesAt(entryContentTypes, 0x1e) and
      not buf.bytesAt(entryRelsFile, 0x1e) and
      not buf.bytesAt(entryDocProps, 0x1e) and
      not buf.bytesAt(entryRelsDir, 0x1e):
    return (ooxNone, false)
  if buf.len <= 25:
    return (ooxNone, false)
  let csize = buf[18].int or (buf[19].int shl 8) or
    (buf[20].int shl 16) or (buf[21].int shl 24)
  var idx = buf.findZipHeader(csize + 49, 6000)
  if idx < 0:
    return (ooxNone, false)
  idx = buf.findZipHeader(idx + 4 + 26, 6000)
  if idx < 0:
    return (ooxNone, false)
  let (kind1, found1) = buf.checkEntry(idx + 4 + 26)
  if found1:
    return (kind1, true)
  idx = buf.findZipHeader(idx + 4 + 26 + 26, 6000)
  if idx < 0:
    return (ooxGeneric, true)
  let (kind2, found2) = buf.checkEntry(idx + 4 + 26)
  if found2:
    return (kind2, true)
  return (ooxGeneric, true)

func isDocx*(buf: openArray[byte]): bool =
  let (kind, found) = buf.matchOoxml()
  return found and kind == ooxDocx
generateFileFunc Docx

func isXlsx*(buf: openArray[byte]): bool =
  let (kind, found) = buf.matchOoxml()
  return found and kind == ooxXlsx
generateFileFunc Xlsx

func isPptx*(buf: openArray[byte]): bool =
  let (kind, found) = buf.matchOoxml()
  return found and kind == ooxPptx
generateFileFunc Pptx

func checkOdf(buf, mimetype: openArray[byte]): bool =
  if 38 + mimetype.len > buf.len:
    return false
  if buf[0] != 'P'.byte or buf[1] != 'K'.byte or
      buf[2] != 0x03'u8 or buf[3] != 0x04:
    return false
  if buf[8] != 0x00'u8 or buf[9] != 0x00:
    return false
  if buf[26] != 0x08'u8 or buf[27] != 0x00:
    return false
  if buf[18].int != mimetype.len or buf[19] != 0x00 or
      buf[20] != 0x00 or buf[21] != 0x00:
    return false
  if buf[22].int != mimetype.len or buf[23] != 0x00 or
      buf[24] != 0x00 or buf[25] != 0x00:
    return false
  if buf[28] != 0x00'u8 or buf[29] != 0x00:
    return false
  if not buf.bytesAt(entryMimetype, 30):
    return false
  return buf.bytesAt(mimetype, 38)

func isOdp*(buf: openArray[byte]): bool =
  return buf.checkOdf(mimeOdp)
generateFileFunc Odp

func isOds*(buf: openArray[byte]): bool =
  return buf.checkOdf(mimeOds)
generateFileFunc Ods

func isOdt*(buf: openArray[byte]): bool =
  return buf.checkOdf(mimeOdt)
generateFileFunc Odt

const
  documentMatcher* = @[
    (typeDoc, isDoc),
    (typeDocx, isDocx),
    (typeXls, isXls),
    (typeXlsx, isXlsx),
    (typePpt, isPpt),
    (typePptx, isPptx),
    (typeOdp, isOdp),
    (typeOds, isOds),
    (typeOdt, isOdt),
  ]
