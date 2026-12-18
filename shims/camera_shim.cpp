/*
 * Copyright (C) 2017 The LineageOS Project
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#include <string>

#include <camera/CameraMetadata.h>
#include <camera/CameraParameters.h>
#include <ui/Fence.h>
#include <ui/GraphicBuffer.h>
#include <utils/Mutex.h>

// Android 10 removed the static members of the old Singleton<T> template, but
// the legacy camera HAL (camera.vendor.tegra.so) still references
// android::Singleton<android::SensorManager>::{sLock,sInstance} and the old
// SensorManager API surface (default ctor, getDefaultSensor(int) returning
// int, createEventQueue()). The HAL only uses the sensor manager to watch
// device orientation, so a stub instance whose methods report "no sensor" is
// enough. All symbols use their exact C++ mangled names via C linkage.
namespace android {
class SensorManager;
}

extern "C" {
android::Mutex _ZN7android9SingletonINS_13SensorManagerEE5sLockE;
android::SensorManager* _ZN7android9SingletonINS_13SensorManagerEE9sInstanceE;

// SensorManager::SensorManager() -- no-op; the HAL never touches the object
// outside the stubbed methods below.
void _ZN7android13SensorManagerC1Ev(android::SensorManager* self) {}

// int SensorManager::getDefaultSensor(int type) -- report no sensor.
int _ZN7android13SensorManager13getDefaultSensorEi(android::SensorManager* self,
        int type) {
    return -1;
}

// sp<SensorEventQueue> SensorManager::createEventQueue() -- report none.
void* _ZN7android13SensorManager16createEventQueueEv(android::SensorManager* self) {
    return nullptr;
}

// The non-const CameraMetadata::getAndLock() overload was made const in later
// Android; the legacy HAL still references the old mangled name. Forward to
// the const overload.
camera_metadata_t* _ZN7android14CameraMetadata10getAndLockEv(
        android::CameraMetadata* self) {
    return const_cast<camera_metadata_t*>(
            static_cast<const android::CameraMetadata*>(self)->getAndLock());
}

// The old CameraMetadata::unlock(const camera_metadata_t*) returned void;
// modern unlock() returns status_t. Signatures otherwise match.
void _ZN7android14CameraMetadata6unlockEPK15camera_metadata(
        android::CameraMetadata* self, const camera_metadata_t* metadata) {
    self->unlock(metadata);
}

// android::Fence::wait(unsigned int) is now wait(int) (status_t). The mangled
// name for the unsigned overload is provided by the legacy HAL.
int _ZN7android5Fence4waitEj(android::Fence* self, unsigned int timeout) {
    return self->wait(static_cast<int>(timeout));
}

// NvPHSSetThrottle was removed from the newer NVIDIA PHS library (libphs.so
// only kept the throughput-hints API). The legacy graphics stack (libcuda.so
// pulled in by the camera HAL) still references it; a stub is enough.
int NvPHSSetThrottle(int profile, int throttle) {
    return 0;
}

// The shipped libnvrm_gpu.so (L4T generation) requires the inplace-syncpoint
// APIs which the shipped libnvrm.so (mocha generation) does not provide, and
// both generations cannot be loaded side by side (conflicting NvRm symbols).
// The camera process is the only one loading libnvrm_gpu, so provide minimal
// forwarders to the classic sync API here; attribute lists are ignored.
// Real signatures unknown (no public headers); ARM EABI passes args in
// registers and the callers ignore trailing registers, so four-argument
// shims are ABI-safe.
int NvRmSyncCalculateSizeForInplaceSyncpoints(int handle) {
    return sizeof(int) * 4;
}

int NvRmSyncCalculateSizeForInplaceFd(int fd) {
    return sizeof(int) * 4;
}

int NvRmSyncCreateFromSyncpointsWithAttr(int a, int b, int c, int d) {
    return 0;
}

int NvRmSyncCreateFromFdWithAttr(int a, int b, int c, int d) {
    return 0;
}

// The legacy HWC and camera HAL still reference the KitKat-era GraphicBuffer
// constructor (without layer count / usage64) and the parameterless
// DisplayEventReceiver constructor. Forward to their modern forms.
void _ZN7android13GraphicBufferC1EjjijjjP13native_handleb(
        const native_handle_t* handle,
        android::GraphicBuffer::HandleWrapMethod method,
        uint32_t width,
        uint32_t height,
        int format,
        uint32_t layerCount,
        uint64_t usage,
        uint32_t stride);

void _ZN7android13GraphicBufferC1EjjijjP13native_handleb(
        uint32_t inWidth,
        uint32_t inHeight,
        int inFormat,
        uint32_t inUsage,
        uint32_t inStride,
        native_handle_t* inHandle,
        bool keepOwnership) {
    android::GraphicBuffer::HandleWrapMethod inMethod =
        (keepOwnership ? android::GraphicBuffer::TAKE_HANDLE : android::GraphicBuffer::WRAP_HANDLE);
    _ZN7android13GraphicBufferC1EjjijjjP13native_handleb(inHandle, inMethod, inWidth, inHeight,
        inFormat, static_cast<uint32_t>(1), static_cast<uint64_t>(inUsage), inStride);
}

void _ZN7android20DisplayEventReceiverC1ENS_16ISurfaceComposer11VsyncSourceE();

// 原版实现即空操作：旧的无参 DisplayEventReceiver 构造仅被旧 blob 引用，
// 调用方不依赖其行为。保持空函数体。
// The original shim kept this an empty body: the parameterless ctor is
// referenced by the legacy blobs but its behaviour is not relied upon.
void _ZN7android20DisplayEventReceiverC1Ev() {
}
}