import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { image } from '@kit.ImageKit'
import { fileIo, fileUri } from '@kit.CoreFileKit'
import { common } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0000
const TAG = 'PhotoService'
const MAX_SIDE = 1024
const JPEG_QUALITY = 80

export class PhotoService {
  static async pickAndSave(context: common.Context): Promise<string> {
    const picker = new photoAccessHelper.PhotoViewPicker()
    const options: photoAccessHelper.PhotoSelectOptions = {
      MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
      maxSelectNumber: 1
    }
    const result = await picker.select(options)
    if (result.photoUris.length === 0) {
      return ''
    }
    return await PhotoService.saveToSandbox(context, result.photoUris[0])
  }

  private static async saveToSandbox(context: common.Context, sourceUri: string): Promise<string> {
    let sourceFile: fileIo.File | undefined = undefined
    let imageSource: image.ImageSource | undefined = undefined
    let pixelMap: image.PixelMap | undefined = undefined
    let packer: image.ImagePacker | undefined = undefined
    let destFile: fileIo.File | undefined = undefined
    try {
      sourceFile = fileIo.openSync(sourceUri, fileIo.OpenMode.READ_ONLY)
      imageSource = image.createImageSource(sourceFile.fd)
      const info = await imageSource.getImageInfo()
      const maxSide = Math.max(info.size.width, info.size.height)
      let targetWidth = info.size.width
      let targetHeight = info.size.height
      if (maxSide > MAX_SIDE) {
        const scale = MAX_SIDE / maxSide
        targetWidth = Math.round(info.size.width * scale)
        targetHeight = Math.round(info.size.height * scale)
      }
      const decodeOptions: image.DecodingOptions = {
        desiredSize: { width: targetWidth, height: targetHeight }
      }
      pixelMap = await imageSource.createPixelMap(decodeOptions)
      packer = image.createImagePacker()
      const packOptions: image.PackingOption = {
        format: 'image/jpeg',
        quality: JPEG_QUALITY
      }
      const buffer = await packer.packToData(pixelMap, packOptions)
      const destPath = `${context.filesDir}/photo-${util.generateRandomUUID()}.jpg`
      destFile = fileIo.openSync(destPath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC)
      fileIo.writeSync(destFile.fd, buffer)
      return destPath
    } finally {
      if (destFile !== undefined) {
        fileIo.closeSync(destFile)
      }
      if (packer !== undefined) {
        await packer.release()
      }
      if (pixelMap !== undefined) {
        await pixelMap.release()
      }
      if (imageSource !== undefined) {
        await imageSource.release()
      }
      if (sourceFile !== undefined) {
        fileIo.closeSync(sourceFile)
      }
    }
  }

  static toImageUri(path: string): string {
    if (path.length === 0) {
      return ''
    }
    return fileUri.getUriFromPath(path)
  }

  static async readBase64(path: string): Promise<string> {
    const stat = fileIo.statSync(path)
    const buffer = new ArrayBuffer(stat.size)
    const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY)
    try {
      fileIo.readSync(file.fd, buffer)
    } finally {
      fileIo.closeSync(file)
    }
    const helper = new util.Base64Helper()
    return helper.encodeToStringSync(new Uint8Array(buffer))
  }

  static delete(path: string): void {
    if (path.length === 0) {
      return
    }
    try {
      fileIo.unlinkSync(path)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'delete photo failed: %{public}s', String(err))
    }
  }
}
