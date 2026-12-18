"""Small Windows Media Foundation sink writer for local review copies. MIT."""
import ctypes as C
from uuid import UUID

p=C.c_void_p
ref=C.byref
q=C.c_longlong
u=C.c_uint
mf=C.WinDLL('mfplat')
rw=C.WinDLL('mfreadwrite')
def check(code):
    if code<0:
        raise OSError(hex(code & 0xffffffff))

def guid(s):
    if len(s)==8:
        s+='-0000-0010-8000-00aa00389b71'
    return C.create_string_buffer(UUID(s).bytes_le)

def invoke(obj,i,*args):
    address=C.cast(obj,C.POINTER(C.POINTER(p)))[0][i]
    fn=C.WINFUNCTYPE(C.c_long,p,*[type(a) if isinstance(a,(q,u)) else p for a in args])(address)
    check(fn(obj,*args))

def media(kind,codec,attrs):
    obj=p()
    check(mf.MFCreateMediaType(ref(obj)))
    invoke(obj,24,guid('48eba18e-f8c9-4687-bf11-0a74c9f96a8f'),guid(kind))
    invoke(obj,24,guid('f7e34c9a-42e8-4714-b74b-cb29d72c35e5'),guid(codec))
    for key,v in attrs.items():
        if isinstance(v,tuple):
            invoke(obj,22,guid(key),q(v[0]<<32|v[1]))
        else:
            invoke(obj,21,guid(key),u(v))
    return obj

class Writer:
    def __init__(self,path,w,h,fps=10):
        check(C.windll.ole32.CoInitializeEx(None,0))
        check(mf.MFStartup(0x20070,0))
        self.s=p()
        check(rw.MFCreateSinkWriterFromURL(C.c_wchar_p(str(path)),None,None,ref(self.s)))
        self.tick=10000000//fps
        video={'1652c33d-d6b2-4012-b834-72030849a37d':(w,h),
               'c459a2e8-3d2c-4e44-b132-fee5156c7bb0':(fps,1),
               'c6376a1e-8d0a-4027-be45-6d9a0ad39bb6':(1,1),
               'e2724bb8-e676-4806-b4b2-a8d6efb44ccd':2}
        audio={'37e48bf5-645e-4c5b-89de-ada9e29b696a':2,
               '5faeeae7-0290-4c31-9e8a-c534f68d9dba':48000,
               'f2deb57f-40fa-4764-aa33-ed4f2d1ff669':16}
        self.v=self.stream('73646976','34363248','3231564e',video,{'20332624-fb0d-4d9e-bd0d-cbf6786c102e':5500000},{})
        rate='1aab75c8-cfef-451c-ab95-ac034b8e1731'
        self.a=self.stream('73647561','00001610','00000001',audio,{rate:20000},
                           {rate:192000,'322de230-9eeb-43bd-ab7a-ff412251541d':4})
        invoke(self.s,5)
    def stream(self,kind,codec,raw,common,extra,source):
        out=media(kind,codec,{**common,**extra})
        idx=u()
        invoke(self.s,3,out,ref(idx))
        inp=media(kind,raw,{**common,**source})
        invoke(self.s,4,idx,inp,None)
        invoke(inp,2)
        invoke(out,2)
        return idx
    def write(self,idx,n,data):
        buf=p()
        sample=p()
        dest=p()
        check(mf.MFCreateMemoryBuffer(len(data),ref(buf)))
        invoke(buf,3,ref(dest),None,None)
        C.memmove(dest,data,len(data))
        invoke(buf,4)
        invoke(buf,6,u(len(data)))
        check(mf.MFCreateSample(ref(sample)))
        invoke(sample,42,buf)
        invoke(sample,36,q(n*self.tick))
        invoke(sample,38,q(self.tick))
        invoke(self.s,6,idx,sample)
        invoke(sample,2)
        invoke(buf,2)
    def close(self):
        invoke(self.s,11)
        invoke(self.s,2)
        mf.MFShutdown()
        C.windll.ole32.CoUninitialize()
