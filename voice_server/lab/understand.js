(function dartProgram(){function copyProperties(a,b){var t=Object.keys(a)
for(var s=0;s<t.length;s++){var r=t[s]
b[r]=a[r]}}function mixinPropertiesHard(a,b){var t=Object.keys(a)
for(var s=0;s<t.length;s++){var r=t[s]
if(!b.hasOwnProperty(r)){b[r]=a[r]}}}function mixinPropertiesEasy(a,b){Object.assign(b,a)}var z=function(){var t=function(){}
t.prototype={p:{}}
var s=new t()
if(!(Object.getPrototypeOf(s)&&Object.getPrototypeOf(s).p===t.prototype.p))return false
try{if(typeof navigator!="undefined"&&typeof navigator.userAgent=="string"&&navigator.userAgent.indexOf("Chrome/")>=0)return true
if(typeof version=="function"&&version.length==0){var r=version()
if(/^\d+\.\d+\.\d+\.\d+$/.test(r))return true}}catch(q){}return false}()
function inherit(a,b){a.prototype.constructor=a
a.prototype["$i"+a.name]=a
if(b!=null){if(z){Object.setPrototypeOf(a.prototype,b.prototype)
return}var t=Object.create(b.prototype)
copyProperties(a.prototype,t)
a.prototype=t}}function inheritMany(a,b){for(var t=0;t<b.length;t++){inherit(b[t],a)}}function mixinEasy(a,b){mixinPropertiesEasy(b.prototype,a.prototype)
a.prototype.constructor=a}function mixinHard(a,b){mixinPropertiesHard(b.prototype,a.prototype)
a.prototype.constructor=a}function lazy(a,b,c,d){var t=a
a[b]=t
a[c]=function(){if(a[b]===t){a[b]=d()}a[c]=function(){return this[b]}
return a[b]}}function lazyFinal(a,b,c,d){var t=a
a[b]=t
a[c]=function(){if(a[b]===t){var s=d()
if(a[b]!==t){A.fR(b)}a[b]=s}var r=a[b]
a[c]=function(){return r}
return r}}function makeConstList(a,b){if(b!=null)A.n(a,b)
a.$flags=7
return a}function convertToFastObject(a){function t(){}t.prototype=a
new t()
return a}function convertAllToFastObject(a){for(var t=0;t<a.length;++t){convertToFastObject(a[t])}}var y=0
function instanceTearOffGetter(a,b){var t=null
return a?function(c){if(t===null)t=A.cL(b)
return new t(c,this)}:function(){if(t===null)t=A.cL(b)
return new t(this,null)}}function staticTearOffGetter(a){var t=null
return function(){if(t===null)t=A.cL(a).prototype
return t}}var x=0
function tearOffParameters(a,b,c,d,e,f,g,h,i,j){if(typeof h=="number"){h+=x}return{co:a,iS:b,iI:c,rC:d,dV:e,cs:f,fs:g,fT:h,aI:i||0,nDA:j}}function installStaticTearOff(a,b,c,d,e,f,g,h){var t=tearOffParameters(a,true,false,c,d,e,f,g,h,false)
var s=staticTearOffGetter(t)
a[b]=s}function installInstanceTearOff(a,b,c,d,e,f,g,h,i,j){c=!!c
var t=tearOffParameters(a,false,c,d,e,f,g,h,i,!!j)
var s=instanceTearOffGetter(c,t)
a[b]=s}function setOrUpdateInterceptorsByTag(a){var t=v.interceptorsByTag
if(!t){v.interceptorsByTag=a
return}copyProperties(a,t)}function setOrUpdateLeafTags(a){var t=v.leafTags
if(!t){v.leafTags=a
return}copyProperties(a,t)}function updateTypes(a){var t=v.types
var s=t.length
t.push.apply(t,a)
return s}function updateHolder(a,b){copyProperties(b,a)
return a}var hunkHelpers=function(){var t=function(a,b,c,d,e){return function(f,g,h,i){return installInstanceTearOff(f,g,a,b,c,d,[h],i,e,false)}},s=function(a,b,c,d){return function(e,f,g,h){return installStaticTearOff(e,f,a,b,c,[g],h,d)}}
return{inherit:inherit,inheritMany:inheritMany,mixin:mixinEasy,mixinHard:mixinHard,installStaticTearOff:installStaticTearOff,installInstanceTearOff:installInstanceTearOff,_instance_0u:t(0,0,null,["$0"],0),_instance_1u:t(0,1,null,["$1"],0),_instance_2u:t(0,2,null,["$2"],0),_instance_0i:t(1,0,null,["$0"],0),_instance_1i:t(1,1,null,["$1"],0),_instance_2i:t(1,2,null,["$2"],0),_static_0:s(0,null,["$0"],0),_static_1:s(1,null,["$1"],0),_static_2:s(2,null,["$2"],0),makeConstList:makeConstList,lazy:lazy,lazyFinal:lazyFinal,updateHolder:updateHolder,convertToFastObject:convertToFastObject,updateTypes:updateTypes,setOrUpdateInterceptorsByTag:setOrUpdateInterceptorsByTag,setOrUpdateLeafTags:setOrUpdateLeafTags}}()
function initializeDeferredHunk(a){x=v.types.length
a(hunkHelpers,v,w,$)}var J={
ei(a,b){if(a<0||a>4294967295)throw A.d(A.bt(a,0,4294967295,"length",null))
return J.ek(new Array(a),b)},
ej(a,b){if(a<0)throw A.d(A.bM("Length must be a non-negative integer: "+a))
return A.n(new Array(a),b.h("m<0>"))},
ek(a,b){var t=A.n(a,b.h("m<0>"))
t.$flags=1
return t},
d4(a){if(a<256)switch(a){case 9:case 10:case 11:case 12:case 13:case 32:case 133:case 160:return!0
default:return!1}switch(a){case 5760:case 8192:case 8193:case 8194:case 8195:case 8196:case 8197:case 8198:case 8199:case 8200:case 8201:case 8202:case 8232:case 8233:case 8239:case 8287:case 12288:case 65279:return!0
default:return!1}},
el(a,b){var t,s
for(t=a.length;b<t;){s=a.charCodeAt(b)
if(s!==32&&s!==13&&!J.d4(s))break;++b}return b},
em(a,b){var t,s,r
for(t=a.length;b>0;b=s){s=b-1
if(!(s<t))return A.e(a,s)
r=a.charCodeAt(s)
if(r!==32&&r!==13&&!J.d4(r))break}return b},
a9(a){if(typeof a=="number"){if(Math.floor(a)==a)return J.aA.prototype
return J.bn.prototype}if(typeof a=="string")return J.a0.prototype
if(a==null)return J.aB.prototype
if(typeof a=="boolean")return J.bm.prototype
if(Array.isArray(a))return J.m.prototype
if(typeof a=="function")return J.aD.prototype
if(typeof a=="object"){if(a instanceof A.h){return a}else{return J.am.prototype}}if(!(a instanceof A.h))return J.X.prototype
return a},
dH(a){if(a==null)return a
if(Array.isArray(a))return J.m.prototype
if(!(a instanceof A.h))return J.X.prototype
return a},
fC(a){if(typeof a=="string")return J.a0.prototype
if(a==null)return a
if(Array.isArray(a))return J.m.prototype
if(!(a instanceof A.h))return J.X.prototype
return a},
fD(a){if(typeof a=="string")return J.a0.prototype
if(a==null)return a
if(!(a instanceof A.h))return J.X.prototype
return a},
bK(a,b){if(a==null)return b==null
if(typeof a!="object")return b!=null&&a===b
return J.a9(a).L(a,b)},
cV(a,b){return J.fD(a).a_(a,b)},
e7(a,b){return J.dH(a).E(a,b)},
bL(a){return J.a9(a).gB(a)},
cW(a){return J.dH(a).gl(a)},
ct(a){return J.fC(a).gn(a)},
e8(a){return J.a9(a).gH(a)},
bb(a){return J.a9(a).i(a)},
bk:function bk(){},
bm:function bm(){},
aB:function aB(){},
am:function am(){},
V:function V(){},
bX:function bX(){},
X:function X(){},
aD:function aD(){},
m:function m(a){this.$ti=a},
bl:function bl(){},
bP:function bP(a){this.$ti=a},
J:function J(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
aC:function aC(){},
aA:function aA(){},
bn:function bn(){},
a0:function a0(){}},A={cv:function cv(){},
cM(a){var t,s
for(t=$.y.length,s=0;s<t;++s)if(a===$.y[s])return!0
return!1},
d2(){return new A.aU("No element")},
bq:function bq(a){this.a=a},
aw:function aw(){},
O:function O(){},
aV:function aV(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
aH:function aH(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
aI:function aI(){},
ax:function ax(a,b,c){this.a=a
this.b=b
this.$ti=c},
aJ:function aJ(a,b,c){var _=this
_.a=null
_.b=a
_.c=b
_.$ti=c},
aK:function aK(a,b,c){this.a=a
this.b=b
this.$ti=c},
S:function S(a,b,c){this.a=a
this.b=b
this.$ti=c},
a4:function a4(a,b,c){this.a=a
this.b=b
this.$ti=c},
eg(){throw A.d(A.cC("Cannot modify constant Set"))},
dP(a){var t=A.dO(a)
if(t!=null)return t
return"minified:"+a},
a(a){var t
if(typeof a=="string")return a
if(typeof a=="number"){if(a!==0)return""+a}else if(!0===a)return"true"
else if(!1===a)return"false"
else if(a==null)return"null"
t=J.bb(a)
return t},
aN(a){var t,s=$.da
if(s==null)s=$.da=Symbol("identityHashCode")
t=a[s]
if(t==null){t=Math.random()*0x3fffffff|0
a[s]=t}return t},
aO(a){var t,s
if(!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(a))return null
t=parseFloat(a)
if(isNaN(t)){s=B.b.a6(a)
if(s==="NaN"||s==="+NaN"||s==="-NaN")return t
return null}return t},
bs(a){var t,s,r,q
if(a instanceof A.h)return A.x(A.bI(a),null)
t=J.a9(a)
if(t===B.S||t===B.T||u.o.b(a)){s=B.F(a)
if(s!=="Object"&&s!=="")return s
r=a.constructor
if(typeof r=="function"){q=r.name
if(typeof q=="string"&&q!=="Object"&&q!=="")return q}}return A.x(A.bI(a),null)},
eo(a){var t,s,r
if(typeof a=="number"||A.cJ(a))return J.bb(a)
if(typeof a=="string")return JSON.stringify(a)
if(a instanceof A.U)return a.i(0)
t=$.e5()
for(s=0;s<1;++s){r=t[s].aQ(a)
if(r!=null)return r}return"Instance of '"+A.bs(a)+"'"},
o(a){var t
if(a<=65535)return String.fromCharCode(a)
if(a<=1114111){t=a-65536
return String.fromCharCode((B.d.ag(t,10)|55296)>>>0,t&1023|56320)}throw A.d(A.bt(a,0,1114111,null,null))},
e(a,b){if(a==null)J.ct(a)
throw A.d(A.dE(a,b))},
dE(a,b){var t,s="index"
if(!A.dx(b))return new A.Z(!0,b,s,null)
t=J.ct(a)
if(b<0||b>=t)return A.cu(b,t,a,s)
return A.db(b,s)},
d(a){return A.q(a,new Error())},
q(a,b){var t
if(a==null)a=new A.aW()
b.dartException=a
t=A.fS
if("defineProperty" in Object){Object.defineProperty(b,"message",{get:t})
b.name=""}else b.toString=t
return b},
fS(){return J.bb(this.dartException)},
cm(a,b){throw A.q(a,b==null?new Error():b)},
dM(a,b,c){var t
if(b==null)b=0
if(c==null)c=0
t=Error()
A.cm(A.f2(a,b,c),t)},
f2(a,b,c){var t,s,r,q,p,o,n,m,l
if(typeof b=="string")t=b
else{s="[]=;add;removeWhere;retainWhere;removeRange;setRange;setInt8;setInt16;setInt32;setUint8;setUint16;setUint32;setFloat32;setFloat64".split(";")
r=s.length
q=b
if(q>r){c=q/r|0
q%=r}t=s[q]}p=typeof c=="string"?c:"modify;remove from;add to".split(";")[c]
o=u.j.b(a)?"list":"ByteData"
n=a.$flags|0
m="a "
if((n&4)!==0)l="constant "
else if((n&2)!==0){l="unmodifiable "
m="an "}else l=(n&1)!==0?"fixed-length ":""
return new A.aX("'"+t+"': Cannot "+p+" "+m+l+o)},
au(a){throw A.d(A.G(a))},
R(a){var t,s,r,q,p,o
a=A.dL(a.replace(String({}),"$receiver$"))
t=a.match(/\\\$[a-zA-Z]+\\\$/g)
if(t==null)t=A.n([],u.s)
s=t.indexOf("\\$arguments\\$")
r=t.indexOf("\\$argumentsExpr\\$")
q=t.indexOf("\\$expr\\$")
p=t.indexOf("\\$method\\$")
o=t.indexOf("\\$receiver\\$")
return new A.bY(a.replace(new RegExp("\\\\\\$arguments\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$argumentsExpr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$expr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$method\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$receiver\\\\\\$","g"),"((?:x|[^x])*)"),s,r,q,p,o)},
bZ(a){return function($expr$){var $argumentsExpr$="$arguments$"
try{$expr$.$method$($argumentsExpr$)}catch(t){return t.message}}(a)},
de(a){return function($expr$){try{$expr$.$method$}catch(t){return t.message}}(a)},
cw(a,b){var t=b==null,s=t?null:b.method
return new A.bo(a,s,t?null:b.receiver)},
fT(a){if(a==null)return new A.bV(a)
if(typeof a!=="object")return a
if("dartException" in a)return A.ac(a,a.dartException)
return A.fw(a)},
ac(a,b){if(u.C.b(b))if(b.$thrownJsError==null)b.$thrownJsError=a
return b},
fw(a){var t,s,r,q,p,o,n,m,l,k,j,i,h
if(!("message" in a))return a
t=a.message
if("number" in a&&typeof a.number=="number"){s=a.number
r=s&65535
if((B.d.ag(s,16)&8191)===10)switch(r){case 438:return A.ac(a,A.cw(A.a(t)+" (Error "+r+")",null))
case 445:case 5007:A.a(t)
return A.ac(a,new A.aM())}}if(a instanceof TypeError){q=$.dR()
p=$.dS()
o=$.dT()
n=$.dU()
m=$.dX()
l=$.dY()
k=$.dW()
$.dV()
j=$.e_()
i=$.dZ()
h=q.C(t)
if(h!=null)return A.ac(a,A.cw(A.p(t),h))
else{h=p.C(t)
if(h!=null){h.method="call"
return A.ac(a,A.cw(A.p(t),h))}else if(o.C(t)!=null||n.C(t)!=null||m.C(t)!=null||l.C(t)!=null||k.C(t)!=null||n.C(t)!=null||j.C(t)!=null||i.C(t)!=null){A.p(t)
return A.ac(a,new A.aM())}}return A.ac(a,new A.by(typeof t=="string"?t:""))}if(a instanceof RangeError){if(typeof t=="string"&&t.indexOf("call stack")!==-1)return new A.aT()
t=function(b){try{return String(b)}catch(g){}return null}(a)
return A.ac(a,new A.Z(!1,null,null,typeof t=="string"?t.replace(/^RangeError:\s*/,""):t))}if(typeof InternalError=="function"&&a instanceof InternalError)if(typeof t=="string"&&t==="too much recursion")return new A.aT()
return a},
dJ(a){if(a==null)return J.bL(a)
if(typeof a=="object")return A.aN(a)
return J.bL(a)},
fy(a){if(typeof a=="number")return B.c.gB(a)
if(a instanceof A.bH)return A.aN(a)
return A.dJ(a)},
dG(a,b){var t,s,r,q=a.length
for(t=0;t<q;t=r){s=t+1
r=s+1
b.u(0,a[t],a[s])}return b},
fB(a,b){var t,s=a.length
for(t=0;t<s;++t)b.m(0,a[t])
return b},
ef(a1){var t,s,r,q,p,o,n,m,l,k,j=a1.co,i=a1.iS,h=a1.iI,g=a1.nDA,f=a1.aI,e=a1.fs,d=a1.cs,c=e[0],b=d[0],a=j[c],a0=a1.fT
a0.toString
t=i?Object.create(new A.bv().constructor.prototype):Object.create(new A.ag(null,null).constructor.prototype)
t.$initialize=t.constructor
s=i?function static_tear_off(){this.$initialize()}:function tear_off(a2,a3){this.$initialize(a2,a3)}
t.constructor=s
s.prototype=t
t.$_name=c
t.$_target=a
r=!i
if(r)q=A.d0(c,a,h,g)
else{t.$static_name=c
q=a}t.$S=A.eb(a0,i,h)
t[b]=q
for(p=q,o=1;o<e.length;++o){n=e[o]
if(typeof n=="string"){m=j[n]
l=n
n=m}else l=""
k=d[o]
if(k!=null){if(r)n=A.d0(l,n,h,g)
t[k]=n}if(o===f)p=n}t.$C=p
t.$R=a1.rC
t.$D=a1.dV
return s},
eb(a,b,c){if(typeof a=="number")return a
if(typeof a=="string"){if(b)throw A.d("Cannot compute signature for static tearoff.")
return function(d,e){return function(){return e(this,d)}}(a,A.e9)}throw A.d("Error in functionType of tearoff")},
ec(a,b,c,d){var t=A.d_
switch(b?-1:a){case 0:return function(e,f){return function(){return f(this)[e]()}}(c,t)
case 1:return function(e,f){return function(g){return f(this)[e](g)}}(c,t)
case 2:return function(e,f){return function(g,h){return f(this)[e](g,h)}}(c,t)
case 3:return function(e,f){return function(g,h,i){return f(this)[e](g,h,i)}}(c,t)
case 4:return function(e,f){return function(g,h,i,j){return f(this)[e](g,h,i,j)}}(c,t)
case 5:return function(e,f){return function(g,h,i,j,k){return f(this)[e](g,h,i,j,k)}}(c,t)
default:return function(e,f){return function(){return e.apply(f(this),arguments)}}(d,t)}},
d0(a,b,c,d){if(c)return A.ee(a,b,d)
return A.ec(b.length,d,a,b)},
ed(a,b,c,d){var t=A.d_,s=A.ea
switch(b?-1:a){case 0:throw A.d(new A.bu("Intercepted function with no arguments."))
case 1:return function(e,f,g){return function(){return f(this)[e](g(this))}}(c,s,t)
case 2:return function(e,f,g){return function(h){return f(this)[e](g(this),h)}}(c,s,t)
case 3:return function(e,f,g){return function(h,i){return f(this)[e](g(this),h,i)}}(c,s,t)
case 4:return function(e,f,g){return function(h,i,j){return f(this)[e](g(this),h,i,j)}}(c,s,t)
case 5:return function(e,f,g){return function(h,i,j,k){return f(this)[e](g(this),h,i,j,k)}}(c,s,t)
case 6:return function(e,f,g){return function(h,i,j,k,l){return f(this)[e](g(this),h,i,j,k,l)}}(c,s,t)
default:return function(e,f,g){return function(){var r=[g(this)]
Array.prototype.push.apply(r,arguments)
return e.apply(f(this),r)}}(d,s,t)}},
ee(a,b,c){var t,s
if($.cY==null)$.cY=A.cX("interceptor")
if($.cZ==null)$.cZ=A.cX("receiver")
t=b.length
s=A.ed(t,c,a,b)
return s},
cL(a){return A.ef(a)},
e9(a,b){return A.c3(v.typeUniverse,A.bI(a.a),b)},
d_(a){return a.a},
ea(a){return a.b},
cX(a){var t,s,r,q=new A.ag("receiver","interceptor"),p=Object.getOwnPropertyNames(q)
p.$flags=1
t=p
for(p=t.length,s=0;s<p;++s){r=t[s]
if(q[r]===a)return r}throw A.d(A.bM("Field name "+a+" not found."))},
dI(a){return v.getIsolateTag(a)},
fA(a,b){var t=b.length,s=v.rttc[""+t+";"+a]
if(s==null)return null
if(t===0)return s
if(t===s.length)return s.apply(null,b)
return s(b)},
d5(a,b,c,d,e,f){var t=b?"m":"",s=c?"":"i",r=d?"u":"",q=e?"s":"",p=function(g,h){try{return new RegExp(g,h)}catch(o){return o}}(a,t+s+r+q+f)
if(p instanceof RegExp)return p
throw A.d(new A.bN("Illegal RegExp pattern ("+String(p)+")",a))},
fO(a,b,c){var t=a.indexOf(b,c)
return t>=0},
dF(a){if(a.indexOf("$",0)>=0)return a.replace(/\$/g,"$$$$")
return a},
dL(a){if(/[[\]{}()*+?.\\^$|]/.test(a))return a.replace(/[[\]{}()*+?.\\^$|]/g,"\\$&")
return a},
ad(a,b,c){var t
if(typeof b=="string")return A.fQ(a,b,c)
if(b instanceof A.al){t=b.gae()
t.lastIndex=0
return a.replace(t,A.dF(c))}return A.fP(a,b,c)},
fP(a,b,c){var t,s,r,q
for(t=J.cV(b,a),t=t.gl(t),s=0,r="";t.j();){q=t.gk()
r=r+a.substring(s,q.gT())+c
s=q.gO()}t=r+a.substring(s)
return t.charCodeAt(0)==0?t:t},
fQ(a,b,c){var t,s,r
if(b===""){if(a==="")return c
t=a.length
for(s=c,r=0;r<t;++r)s=s+a[r]+c
return s.charCodeAt(0)==0?s:s}if(a.indexOf(b,0)<0)return a
if(a.length<500||c.indexOf("$",0)>=0)return a.split(b).join(c)
return a.replace(new RegExp(A.dL(b),"g"),A.dF(c))},
dC(a){return a},
cl(a,b,c,d){var t,s,r,q,p,o,n
for(t=b.a_(0,a),t=new A.aY(t.a,t.b,t.c),s=u.F,r=0,q="";t.j();){p=t.d
if(p==null)p=s.a(p)
o=p.b
n=o.index
q=q+A.a(A.dC(B.b.D(a,r,n)))+A.a(c.$1(p))
r=n+o[0].length}t=q+A.a(A.dC(B.b.N(a,r)))
return t.charCodeAt(0)==0?t:t},
ah:function ah(){},
C:function C(a,b,c){this.a=a
this.b=b
this.$ti=c},
aZ:function aZ(a,b){this.a=a
this.$ti=b},
T:function T(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
ay:function ay(a,b){this.a=a
this.$ti=b},
ai:function ai(){},
av:function av(a,b,c){this.a=a
this.b=b
this.$ti=c},
az:function az(a,b){this.a=a
this.$ti=b},
aR:function aR(){},
bY:function bY(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
aM:function aM(){},
bo:function bo(a,b,c){this.a=a
this.b=b
this.c=c},
by:function by(a){this.a=a},
bV:function bV(a){this.a=a},
U:function U(){},
be:function be(){},
bx:function bx(){},
bv:function bv(){},
ag:function ag(a,b){this.a=a
this.b=b},
bu:function bu(a){this.a=a},
K:function K(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
bS:function bS(a,b){this.a=a
this.b=b
this.c=null},
aG:function aG(a,b){this.a=a
this.$ti=b},
M:function M(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
L:function L(a,b){this.a=a
this.$ti=b},
aF:function aF(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
a1:function a1(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
al:function al(a,b){var _=this
_.a=a
_.b=b
_.e=_.d=_.c=null},
bD:function bD(a){this.b=a},
bz:function bz(a,b,c){this.a=a
this.b=b
this.c=c},
aY:function aY(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
bw:function bw(a,b){this.a=a
this.c=b},
bF:function bF(a,b,c){this.a=a
this.b=b
this.c=c},
bG:function bG(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
cB(a,b){var t=b.c
return t==null?b.c=A.b3(a,"d1",[b.x]):t},
dc(a){var t=a.w
if(t===6||t===7)return A.dc(a.x)
return t===11||t===12},
es(a){return a.as},
as(a){return A.cG(v.typeUniverse,a,!1)},
a7(a0,a1,a2,a3){var t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=a1.w
switch(a){case 5:case 1:case 2:case 3:case 4:return a1
case 6:t=a1.x
s=A.a7(a0,t,a2,a3)
if(s===t)return a1
return A.dm(a0,s,!0)
case 7:t=a1.x
s=A.a7(a0,t,a2,a3)
if(s===t)return a1
return A.dl(a0,s,!0)
case 8:r=a1.y
q=A.aq(a0,r,a2,a3)
if(q===r)return a1
return A.b3(a0,a1.x,q)
case 9:p=a1.x
o=A.a7(a0,p,a2,a3)
n=a1.y
m=A.aq(a0,n,a2,a3)
if(o===p&&m===n)return a1
return A.cE(a0,o,m)
case 10:l=a1.x
k=a1.y
j=A.aq(a0,k,a2,a3)
if(j===k)return a1
return A.dn(a0,l,j)
case 11:i=a1.x
h=A.a7(a0,i,a2,a3)
g=a1.y
f=A.fs(a0,g,a2,a3)
if(h===i&&f===g)return a1
return A.dk(a0,h,f)
case 12:e=a1.y
a3+=e.length
d=A.aq(a0,e,a2,a3)
p=a1.x
o=A.a7(a0,p,a2,a3)
if(d===e&&o===p)return a1
return A.cF(a0,o,d,!0)
case 13:c=a1.x
if(c<a3)return a1
b=a2[c-a3]
if(b==null)return a1
return b
default:throw A.d(A.bd("Attempted to substitute unexpected RTI kind "+a))}},
aq(a,b,c,d){var t,s,r,q,p=b.length,o=A.c4(p)
for(t=!1,s=0;s<p;++s){r=b[s]
q=A.a7(a,r,c,d)
if(q!==r)t=!0
o[s]=q}return t?o:b},
ft(a,b,c,d){var t,s,r,q,p,o,n=b.length,m=A.c4(n)
for(t=!1,s=0;s<n;s+=3){r=b[s]
q=b[s+1]
p=b[s+2]
o=A.a7(a,p,c,d)
if(o!==p)t=!0
m.splice(s,3,r,q,o)}return t?m:b},
fs(a,b,c,d){var t,s=b.a,r=A.aq(a,s,c,d),q=b.b,p=A.aq(a,q,c,d),o=b.c,n=A.ft(a,o,c,d)
if(r===s&&p===q&&n===o)return b
t=new A.bB()
t.a=r
t.b=p
t.c=n
return t},
n(a,b){a[v.arrayRti]=b
return a},
dD(a){var t=a.$S
if(t!=null){if(typeof t=="number")return A.fF(t)
return a.$S()}return null},
fG(a,b){var t
if(A.dc(b))if(a instanceof A.U){t=A.dD(a)
if(t!=null)return t}return A.bI(a)},
bI(a){if(a instanceof A.h)return A.i(a)
if(Array.isArray(a))return A.F(a)
return A.cI(J.a9(a))},
F(a){var t=a[v.arrayRti],s=u.b
if(t==null)return s
if(t.constructor!==s.constructor)return s
return t},
i(a){var t=a.$ti
return t!=null?t:A.cI(a)},
cI(a){var t=a.constructor,s=t.$ccache
if(s!=null)return s
return A.fa(a,t)},
fa(a,b){var t=a instanceof A.U?Object.getPrototypeOf(Object.getPrototypeOf(a)).constructor:b,s=A.eO(v.typeUniverse,t.name)
b.$ccache=s
return s},
fF(a){var t,s=v.types,r=s[a]
if(typeof r=="string"){t=A.cG(v.typeUniverse,r,!1)
s[a]=t
return t}return r},
fE(a){return A.ar(A.i(a))},
fr(a){var t=a instanceof A.U?A.dD(a):null
if(t!=null)return t
if(u.R.b(a))return J.e8(a).a
if(Array.isArray(a))return A.F(a)
return A.bI(a)},
ar(a){var t=a.r
return t==null?a.r=new A.bH(a):t},
f9(a){var t=this
t.b=A.fq(t)
return t.b(a)},
fq(a){var t,s,r,q,p
if(a===u.K)return A.fh
if(A.aa(a))return A.fl
t=a.w
if(t===6)return A.f7
if(t===1)return A.dA
if(t===7)return A.fb
s=A.fp(a)
if(s!=null)return s
if(t===8){r=a.x
if(a.y.every(A.aa)){a.f="$i"+r
if(r==="N")return A.fe
if(a===u.m)return A.fd
return A.fk}}else if(t===10){q=A.fA(a.x,a.y)
p=q==null?A.dA:q
return p==null?A.cH(p):p}return A.f5},
fp(a){if(a.w===8){if(a===u.S)return A.dx
if(a===u.i||a===u.H)return A.ff
if(a===u.N)return A.fj
if(a===u.y)return A.cJ}return null},
f8(a){var t=this,s=A.f4
if(A.aa(t))s=A.eZ
else if(t===u.K)s=A.cH
else if(A.at(t)){s=A.f6
if(t===u.t)s=A.eU
else if(t===u.u)s=A.eY
else if(t===u.c)s=A.eR
else if(t===u.n)s=A.ds
else if(t===u.I)s=A.eT
else if(t===u.B)s=A.eW}else if(t===u.S)s=A.b5
else if(t===u.N)s=A.p
else if(t===u.y)s=A.eQ
else if(t===u.H)s=A.eX
else if(t===u.i)s=A.eS
else if(t===u.m)s=A.eV
t.a=s
return t.a(a)},
f5(a){var t=this
if(a==null)return A.at(t)
return A.fH(v.typeUniverse,A.fG(a,t),t)},
f7(a){if(a==null)return!0
return this.x.b(a)},
fk(a){var t,s=this
if(a==null)return A.at(s)
t=s.f
if(a instanceof A.h)return!!a[t]
return!!J.a9(a)[t]},
fe(a){var t,s=this
if(a==null)return A.at(s)
if(typeof a!="object")return!1
if(Array.isArray(a))return!0
t=s.f
if(a instanceof A.h)return!!a[t]
return!!J.a9(a)[t]},
fd(a){var t=this
if(a==null)return!1
if(typeof a=="object"){if(a instanceof A.h)return!!a[t.f]
return!0}if(typeof a=="function")return!0
return!1},
dy(a){if(typeof a=="object"){if(a instanceof A.h)return u.m.b(a)
return!0}if(typeof a=="function")return!0
return!1},
f4(a){var t=this
if(a==null){if(A.at(t))return a}else if(t.b(a))return a
throw A.q(A.du(a,t),new Error())},
f6(a){var t=this
if(a==null||t.b(a))return a
throw A.q(A.du(a,t),new Error())},
du(a,b){return new A.b1("TypeError: "+A.df(a,A.x(b,null)))},
df(a,b){return A.bi(a)+": type '"+A.x(A.fr(a),null)+"' is not a subtype of type '"+b+"'"},
B(a,b){return new A.b1("TypeError: "+A.df(a,b))},
fb(a){var t=this
return t.x.b(a)||A.cB(v.typeUniverse,t).b(a)},
fh(a){return a!=null},
cH(a){if(a!=null)return a
throw A.q(A.B(a,"Object"),new Error())},
fl(a){return!0},
eZ(a){return a},
dA(a){return!1},
cJ(a){return!0===a||!1===a},
eQ(a){if(!0===a)return!0
if(!1===a)return!1
throw A.q(A.B(a,"bool"),new Error())},
eR(a){if(!0===a)return!0
if(!1===a)return!1
if(a==null)return a
throw A.q(A.B(a,"bool?"),new Error())},
eS(a){if(typeof a=="number")return a
throw A.q(A.B(a,"double"),new Error())},
eT(a){if(typeof a=="number")return a
if(a==null)return a
throw A.q(A.B(a,"double?"),new Error())},
dx(a){return typeof a=="number"&&Math.floor(a)===a},
b5(a){if(typeof a=="number"&&Math.floor(a)===a)return a
throw A.q(A.B(a,"int"),new Error())},
eU(a){if(typeof a=="number"&&Math.floor(a)===a)return a
if(a==null)return a
throw A.q(A.B(a,"int?"),new Error())},
ff(a){return typeof a=="number"},
eX(a){if(typeof a=="number")return a
throw A.q(A.B(a,"num"),new Error())},
ds(a){if(typeof a=="number")return a
if(a==null)return a
throw A.q(A.B(a,"num?"),new Error())},
fj(a){return typeof a=="string"},
p(a){if(typeof a=="string")return a
throw A.q(A.B(a,"String"),new Error())},
eY(a){if(typeof a=="string")return a
if(a==null)return a
throw A.q(A.B(a,"String?"),new Error())},
eV(a){if(A.dy(a))return a
throw A.q(A.B(a,"JSObject"),new Error())},
eW(a){if(a==null)return a
if(A.dy(a))return a
throw A.q(A.B(a,"JSObject?"),new Error())},
dB(a,b){var t,s,r
for(t="",s="",r=0;r<a.length;++r,s=", ")t+=s+A.x(a[r],b)
return t},
fn(a,b){var t,s,r,q,p,o,n=a.x,m=a.y
if(""===n)return"("+A.dB(m,b)+")"
t=m.length
s=n.split(",")
r=s.length-t
for(q="(",p="",o=0;o<t;++o,p=", "){q+=p
if(r===0)q+="{"
q+=A.x(m[o],b)
if(r>=0)q+=" "+s[r];++r}return q+"})"},
dv(a2,a3,a4){var t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=", ",a1=null
if(a4!=null){t=a4.length
if(a3==null)a3=A.n([],u.s)
else a1=a3.length
s=a3.length
for(r=t;r>0;--r)B.a.m(a3,"T"+(s+r))
for(q=u.X,p="<",o="",r=0;r<t;++r,o=a0){n=a3.length
m=n-1-r
if(!(m>=0))return A.e(a3,m)
p=p+o+a3[m]
l=a4[r]
k=l.w
if(!(k===2||k===3||k===4||k===5||l===q))p+=" extends "+A.x(l,a3)}p+=">"}else p=""
q=a2.x
j=a2.y
i=j.a
h=i.length
g=j.b
f=g.length
e=j.c
d=e.length
c=A.x(q,a3)
for(b="",a="",r=0;r<h;++r,a=a0)b+=a+A.x(i[r],a3)
if(f>0){b+=a+"["
for(a="",r=0;r<f;++r,a=a0)b+=a+A.x(g[r],a3)
b+="]"}if(d>0){b+=a+"{"
for(a="",r=0;r<d;r+=3,a=a0){b+=a
if(e[r+1])b+="required "
b+=A.x(e[r+2],a3)+" "+e[r]}b+="}"}if(a1!=null){a3.toString
a3.length=a1}return p+"("+b+") => "+c},
x(a,b){var t,s,r,q,p,o,n,m=a.w
if(m===5)return"erased"
if(m===2)return"dynamic"
if(m===3)return"void"
if(m===1)return"Never"
if(m===4)return"any"
if(m===6){t=a.x
s=A.x(t,b)
r=t.w
return(r===11||r===12?"("+s+")":s)+"?"}if(m===7)return"FutureOr<"+A.x(a.x,b)+">"
if(m===8){q=A.fv(a.x)
p=a.y
return p.length>0?q+("<"+A.dB(p,b)+">"):q}if(m===10)return A.fn(a,b)
if(m===11)return A.dv(a,b,null)
if(m===12)return A.dv(a.x,b,a.y)
if(m===13){o=a.x
n=b.length
o=n-1-o
if(!(o>=0&&o<n))return A.e(b,o)
return b[o]}return"?"},
fv(a){var t=A.dO(a)
if(t!=null)return t
return"minified:"+a},
eP(a,b){var t=a.tR[b]
while(typeof t=="string")t=a.tR[t]
return t},
eO(a,b){var t,s,r,q,p,o=a.eT,n=o[b]
if(n==null)return A.cG(a,b,!1)
else if(typeof n=="number"){t=n
s=A.b4(a,5,"#")
r=A.c4(t)
for(q=0;q<t;++q)r[q]=s
p=A.b3(a,b,r)
o[b]=p
return p}else return n},
eM(a,b){return A.dq(a.tR,b)},
eL(a,b){return A.dq(a.eT,b)},
cG(a,b,c){var t,s=a.eC,r=s.get(b)
if(r!=null)return r
t=A.dp(a,null,b,!1)
s.set(b,t)
return t},
c3(a,b,c){var t,s,r=b.z
if(r==null)r=b.z=new Map()
t=r.get(c)
if(t!=null)return t
s=A.dp(a,b,c,!0)
r.set(c,s)
return s},
eN(a,b,c){var t,s,r,q=b.Q
if(q==null)q=b.Q=new Map()
t=c.as
s=q.get(t)
if(s!=null)return s
r=A.cE(a,b,c.w===9?c.y:[c])
q.set(t,r)
return r},
dp(a,b,c,d){return A.eE(A.ey(a,b,c,d))},
Y(a,b){b.a=A.f8
b.b=A.f9
return b},
b4(a,b,c){var t,s,r=a.eC.get(c)
if(r!=null)return r
t=new A.D(null,null)
t.w=b
t.as=c
s=A.Y(a,t)
a.eC.set(c,s)
return s},
dm(a,b,c){var t,s=b.as+"?",r=a.eC.get(s)
if(r!=null)return r
t=A.eJ(a,b,s,c)
a.eC.set(s,t)
return t},
eJ(a,b,c,d){var t,s,r
if(d){t=b.w
s=!0
if(!A.aa(b))if(!(b===u.P||b===u.T))if(t!==6)s=t===7&&A.at(b.x)
if(s)return b
else if(t===1)return u.P}r=new A.D(null,null)
r.w=6
r.x=b
r.as=c
return A.Y(a,r)},
dl(a,b,c){var t,s=b.as+"/",r=a.eC.get(s)
if(r!=null)return r
t=A.eH(a,b,s,c)
a.eC.set(s,t)
return t},
eH(a,b,c,d){var t,s
if(d){t=b.w
if(A.aa(b)||b===u.K)return b
else if(t===1)return A.b3(a,"d1",[b])
else if(b===u.P||b===u.T)return u.Y}s=new A.D(null,null)
s.w=7
s.x=b
s.as=c
return A.Y(a,s)},
eK(a,b){var t,s,r=""+b+"^",q=a.eC.get(r)
if(q!=null)return q
t=new A.D(null,null)
t.w=13
t.x=b
t.as=r
s=A.Y(a,t)
a.eC.set(r,s)
return s},
b2(a){var t,s,r,q=a.length
for(t="",s="",r=0;r<q;++r,s=",")t+=s+a[r].as
return t},
eG(a){var t,s,r,q,p,o=a.length
for(t="",s="",r=0;r<o;r+=3,s=","){q=a[r]
p=a[r+1]?"!":":"
t+=s+q+p+a[r+2].as}return t},
b3(a,b,c){var t,s,r,q=b
if(c.length>0)q+="<"+A.b2(c)+">"
t=a.eC.get(q)
if(t!=null)return t
s=new A.D(null,null)
s.w=8
s.x=b
s.y=c
if(c.length>0)s.c=c[0]
s.as=q
r=A.Y(a,s)
a.eC.set(q,r)
return r},
cE(a,b,c){var t,s,r,q,p,o
if(b.w===9){t=b.x
s=b.y.concat(c)}else{s=c
t=b}r=t.as+(";<"+A.b2(s)+">")
q=a.eC.get(r)
if(q!=null)return q
p=new A.D(null,null)
p.w=9
p.x=t
p.y=s
p.as=r
o=A.Y(a,p)
a.eC.set(r,o)
return o},
dn(a,b,c){var t,s,r="+"+(b+"("+A.b2(c)+")"),q=a.eC.get(r)
if(q!=null)return q
t=new A.D(null,null)
t.w=10
t.x=b
t.y=c
t.as=r
s=A.Y(a,t)
a.eC.set(r,s)
return s},
dk(a,b,c){var t,s,r,q,p,o=b.as,n=c.a,m=n.length,l=c.b,k=l.length,j=c.c,i=j.length,h="("+A.b2(n)
if(k>0){t=m>0?",":""
h+=t+"["+A.b2(l)+"]"}if(i>0){t=m>0?",":""
h+=t+"{"+A.eG(j)+"}"}s=o+(h+")")
r=a.eC.get(s)
if(r!=null)return r
q=new A.D(null,null)
q.w=11
q.x=b
q.y=c
q.as=s
p=A.Y(a,q)
a.eC.set(s,p)
return p},
cF(a,b,c,d){var t,s=b.as+("<"+A.b2(c)+">"),r=a.eC.get(s)
if(r!=null)return r
t=A.eI(a,b,c,s,d)
a.eC.set(s,t)
return t},
eI(a,b,c,d,e){var t,s,r,q,p,o,n,m
if(e){t=c.length
s=A.c4(t)
for(r=0,q=0;q<t;++q){p=c[q]
if(p.w===1){s[q]=p;++r}}if(r>0){o=A.a7(a,b,s,0)
n=A.aq(a,c,s,0)
return A.cF(a,o,n,c!==n)}}m=new A.D(null,null)
m.w=12
m.x=b
m.y=c
m.as=d
return A.Y(a,m)},
ey(a,b,c,d){return{u:a,e:b,r:c,s:[],p:0,n:d}},
eE(a){var t,s,r,q,p,o,n,m=a.r,l=a.s
for(t=m.length,s=0;s<t;){r=m.charCodeAt(s)
if(r>=48&&r<=57)s=A.eA(s+1,r,m,l)
else if((((r|32)>>>0)-97&65535)<26||r===95||r===36||r===124)s=A.dh(a,s,m,l,!1)
else if(r===46)s=A.dh(a,s,m,l,!0)
else{++s
switch(r){case 44:break
case 58:l.push(!1)
break
case 33:l.push(!0)
break
case 59:l.push(A.a6(a.u,a.e,l.pop()))
break
case 94:l.push(A.eK(a.u,l.pop()))
break
case 35:l.push(A.b4(a.u,5,"#"))
break
case 64:l.push(A.b4(a.u,2,"@"))
break
case 126:l.push(A.b4(a.u,3,"~"))
break
case 60:l.push(a.p)
a.p=l.length
break
case 62:A.eC(a,l)
break
case 38:A.eB(a,l)
break
case 63:q=a.u
l.push(A.dm(q,A.a6(q,a.e,l.pop()),a.n))
break
case 47:q=a.u
l.push(A.dl(q,A.a6(q,a.e,l.pop()),a.n))
break
case 40:l.push(-3)
l.push(a.p)
a.p=l.length
break
case 41:A.ez(a,l)
break
case 91:l.push(a.p)
a.p=l.length
break
case 93:p=l.splice(a.p)
A.di(a.u,a.e,p)
a.p=l.pop()
l.push(p)
l.push(-1)
break
case 123:l.push(a.p)
a.p=l.length
break
case 125:p=l.splice(a.p)
A.eF(a.u,a.e,p)
a.p=l.pop()
l.push(p)
l.push(-2)
break
case 43:o=m.indexOf("(",s)
l.push(m.substring(s,o))
l.push(-4)
l.push(a.p)
a.p=l.length
s=o+1
break
default:throw"Bad character "+r}}}n=l.pop()
return A.a6(a.u,a.e,n)},
eA(a,b,c,d){var t,s,r=b-48
for(t=c.length;a<t;++a){s=c.charCodeAt(a)
if(!(s>=48&&s<=57))break
r=r*10+(s-48)}d.push(r)
return a},
dh(a,b,c,d,e){var t,s,r,q,p,o,n=b+1
for(t=c.length;n<t;++n){s=c.charCodeAt(n)
if(s===46){if(e)break
e=!0}else{if(!((((s|32)>>>0)-97&65535)<26||s===95||s===36||s===124))r=s>=48&&s<=57
else r=!0
if(!r)break}}q=c.substring(b,n)
if(e){t=a.u
p=a.e
if(p.w===9)p=p.x
o=A.eP(t,p.x)[q]
if(o==null)A.cm('No "'+q+'" in "'+A.es(p)+'"')
d.push(A.c3(t,p,o))}else d.push(q)
return n},
eC(a,b){var t,s=a.u,r=A.dg(a,b),q=b.pop()
if(typeof q=="string")b.push(A.b3(s,q,r))
else{t=A.a6(s,a.e,q)
switch(t.w){case 11:b.push(A.cF(s,t,r,a.n))
break
default:b.push(A.cE(s,t,r))
break}}},
ez(a,b){var t,s,r,q=a.u,p=b.pop(),o=null,n=null
if(typeof p=="number")switch(p){case-1:o=b.pop()
break
case-2:n=b.pop()
break
default:b.push(p)
break}else b.push(p)
t=A.dg(a,b)
p=b.pop()
switch(p){case-3:p=b.pop()
if(o==null)o=q.sEA
if(n==null)n=q.sEA
s=A.a6(q,a.e,p)
r=new A.bB()
r.a=t
r.b=o
r.c=n
b.push(A.dk(q,s,r))
return
case-4:b.push(A.dn(q,b.pop(),t))
return
default:throw A.d(A.bd("Unexpected state under `()`: "+A.a(p)))}},
eB(a,b){var t=b.pop()
if(0===t){b.push(A.b4(a.u,1,"0&"))
return}if(1===t){b.push(A.b4(a.u,4,"1&"))
return}throw A.d(A.bd("Unexpected extended operation "+A.a(t)))},
dg(a,b){var t=b.splice(a.p)
A.di(a.u,a.e,t)
a.p=b.pop()
return t},
a6(a,b,c){if(typeof c=="string")return A.b3(a,c,a.sEA)
else if(typeof c=="number"){b.toString
return A.eD(a,b,c)}else return c},
di(a,b,c){var t,s=c.length
for(t=0;t<s;++t)c[t]=A.a6(a,b,c[t])},
eF(a,b,c){var t,s=c.length
for(t=2;t<s;t+=3)c[t]=A.a6(a,b,c[t])},
eD(a,b,c){var t,s,r=b.w
if(r===9){if(c===0)return b.x
t=b.y
s=t.length
if(c<=s)return t[c-1]
c-=s
b=b.x
r=b.w}else if(c===0)return b
if(r!==8)throw A.d(A.bd("Indexed base must be an interface type"))
t=b.y
if(c<=t.length)return t[c-1]
throw A.d(A.bd("Bad index "+c+" for "+b.i(0)))},
fH(a,b,c){var t,s=b.d
if(s==null)s=b.d=new Map()
t=s.get(c)
if(t==null){t=A.l(a,b,null,c,null)
s.set(c,t)}return t},
l(a,b,c,d,e){var t,s,r,q,p,o,n,m,l,k,j
if(b===d)return!0
if(A.aa(d))return!0
t=b.w
if(t===4)return!0
if(A.aa(b))return!1
if(b.w===1)return!0
s=t===13
if(s)if(A.l(a,c[b.x],c,d,e))return!0
r=d.w
q=u.P
if(b===q||b===u.T){if(r===7)return A.l(a,b,c,d.x,e)
return d===q||d===u.T||r===6}if(d===u.K){if(t===7)return A.l(a,b.x,c,d,e)
return t!==6}if(t===7){if(!A.l(a,b.x,c,d,e))return!1
return A.l(a,A.cB(a,b),c,d,e)}if(t===6)return A.l(a,q,c,d,e)&&A.l(a,b.x,c,d,e)
if(r===7){if(A.l(a,b,c,d.x,e))return!0
return A.l(a,b,c,A.cB(a,d),e)}if(r===6)return A.l(a,b,c,q,e)||A.l(a,b,c,d.x,e)
if(s)return!1
q=t!==11
if((!q||t===12)&&d===u.Z)return!0
p=t===10
if(p&&d===u.M)return!0
if(r===12){if(b===u.L)return!0
if(t!==12)return!1
o=b.y
n=d.y
m=o.length
if(m!==n.length)return!1
c=c==null?o:o.concat(c)
e=e==null?n:n.concat(e)
for(l=0;l<m;++l){k=o[l]
j=n[l]
if(!A.l(a,k,c,j,e)||!A.l(a,j,e,k,c))return!1}return A.dw(a,b.x,c,d.x,e)}if(r===11){if(b===u.L)return!0
if(q)return!1
return A.dw(a,b,c,d,e)}if(t===8){if(r!==8)return!1
return A.fc(a,b,c,d,e)}if(p&&r===10)return A.fi(a,b,c,d,e)
return!1},
dw(a2,a3,a4,a5,a6){var t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1
if(!A.l(a2,a3.x,a4,a5.x,a6))return!1
t=a3.y
s=a5.y
r=t.a
q=s.a
p=r.length
o=q.length
if(p>o)return!1
n=o-p
m=t.b
l=s.b
k=m.length
j=l.length
if(p+k<o+j)return!1
for(i=0;i<p;++i){h=r[i]
if(!A.l(a2,q[i],a6,h,a4))return!1}for(i=0;i<n;++i){h=m[i]
if(!A.l(a2,q[p+i],a6,h,a4))return!1}for(i=0;i<j;++i){h=m[n+i]
if(!A.l(a2,l[i],a6,h,a4))return!1}g=t.c
f=s.c
e=g.length
d=f.length
for(c=0,b=0;b<d;b+=3){a=f[b]
for(;;){if(c>=e)return!1
a0=g[c]
c+=3
if(a<a0)return!1
a1=g[c-2]
if(a0<a){if(a1)return!1
continue}h=f[b+1]
if(a1&&!h)return!1
h=g[c-1]
if(!A.l(a2,f[b+2],a6,h,a4))return!1
break}}while(c<e){if(g[c+1])return!1
c+=3}return!0},
fc(a,b,c,d,e){var t,s,r,q,p,o=b.x,n=d.x
while(o!==n){t=a.tR[o]
if(t==null)return!1
if(typeof t=="string"){o=t
continue}s=t[n]
if(s==null)return!1
r=s.length
q=r>0?new Array(r):v.typeUniverse.sEA
for(p=0;p<r;++p)q[p]=A.c3(a,b,s[p])
return A.dr(a,q,null,c,d.y,e)}return A.dr(a,b.y,null,c,d.y,e)},
dr(a,b,c,d,e,f){var t,s=b.length
for(t=0;t<s;++t)if(!A.l(a,b[t],d,e[t],f))return!1
return!0},
fi(a,b,c,d,e){var t,s=b.y,r=d.y,q=s.length
if(q!==r.length)return!1
if(b.x!==d.x)return!1
for(t=0;t<q;++t)if(!A.l(a,s[t],c,r[t],e))return!1
return!0},
at(a){var t=a.w,s=!0
if(!(a===u.P||a===u.T))if(!A.aa(a))if(t!==6)s=t===7&&A.at(a.x)
return s},
aa(a){var t=a.w
return t===2||t===3||t===4||t===5||a===u.X},
dq(a,b){var t,s,r=Object.keys(b),q=r.length
for(t=0;t<q;++t){s=r[t]
a[s]=b[s]}},
c4(a){return a>0?new Array(a):v.typeUniverse.sEA},
D:function D(a,b){var _=this
_.a=a
_.b=b
_.r=_.f=_.d=_.c=null
_.w=0
_.as=_.Q=_.z=_.y=_.x=null},
bB:function bB(){this.c=this.b=this.a=null},
bH:function bH(a){this.a=a},
bA:function bA(){},
b1:function b1(a){this.a=a},
dj(a,b,c){return 0},
b0:function b0(a,b){var _=this
_.a=a
_.e=_.d=_.c=_.b=null
_.$ti=b},
ap:function ap(a,b){this.a=a
this.$ti=b},
a3(a,b,c){return b.h("@<0>").J(c).h("cx<1,2>").a(A.dG(a,new A.K(b.h("@<0>").J(c).h("K<1,2>"))))},
a2(a,b){return new A.K(a.h("@<0>").J(b).h("K<1,2>"))},
d8(a){return new A.I(a.h("I<0>"))},
w(a,b){return b.h("d7<0>").a(A.fB(a,new A.I(b.h("I<0>"))))},
cD(){var t=Object.create(null)
t["<non-identifier-key>"]=t
delete t["<non-identifier-key>"]
return t},
ex(a,b,c){var t=new A.a5(a,b,c.h("a5<0>"))
t.c=a.e
return t},
en(a,b){var t,s,r=A.d8(b)
for(t=a.length,s=0;s<a.length;a.length===t||(0,A.au)(a),++s)r.m(0,b.a(a[s]))
return r},
cy(a,b){var t=A.d8(b)
t.ai(0,a)
return t},
cA(a){var t,s
if(A.cM(a))return"{...}"
t=new A.ao("")
try{s={}
B.a.m($.y,a)
t.a+="{"
s.a=!0
a.G(0,new A.bU(s,t))
t.a+="}"}finally{if(0>=$.y.length)return A.e($.y,-1)
$.y.pop()}s=t.a
return s.charCodeAt(0)==0?s:s},
I:function I(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
bC:function bC(a){this.a=a
this.c=this.b=null},
a5:function a5(a,b,c){var _=this
_.a=a
_.b=b
_.d=_.c=null
_.$ti=c},
an:function an(){},
bU:function bU(a,b){this.a=a
this.b=b},
P:function P(){},
b_:function b_(){},
d6(a,b,c){return new A.aE(a,b)},
f1(a){return a.aV()},
ev(a,b){return new A.c0(a,[],A.fz())},
ew(a,b,c){var t,s=new A.ao(""),r=A.ev(s,b)
r.S(a)
t=s.a
return t.charCodeAt(0)==0?t:t},
bf:function bf(){},
bh:function bh(){},
aE:function aE(a,b){this.a=a
this.b=b},
bp:function bp(a,b){this.a=a
this.b=b},
bQ:function bQ(){},
bR:function bR(a){this.b=a},
c1:function c1(){},
c2:function c2(a,b){this.a=a
this.b=b},
c0:function c0(a,b,c){this.c=a
this.a=b
this.b=c},
d9(a,b,c,d){var t,s=c?J.ej(a,d):J.ei(a,d)
if(a!==0&&b!=null)for(t=0;t<s.length;++t)s[t]=b
return s},
cz(a,b){var t,s=A.n([],b.h("m<0>"))
for(t=a.gl(a);t.j();)B.a.m(s,t.gk())
return s},
A(a){return new A.al(a,A.d5(a,!1,!0,!1,!1,""))},
dd(a,b,c){var t=J.cW(b)
if(!t.j())return a
if(c.length===0){do a+=A.a(t.gk())
while(t.j())}else{a+=A.a(t.gk())
while(t.j())a=a+c+A.a(t.gk())}return a},
bi(a){if(typeof a=="number"||A.cJ(a)||a==null)return J.bb(a)
if(typeof a=="string")return JSON.stringify(a)
return A.eo(a)},
bd(a){return new A.bc(a)},
bM(a){return new A.Z(!1,null,null,a)},
db(a,b){return new A.aP(null,null,!0,a,b,"Value not in range")},
bt(a,b,c,d,e){return new A.aP(b,c,!0,a,d,"Invalid value")},
eq(a,b,c){if(0>a||a>c)throw A.d(A.bt(a,0,c,"start",null))
if(b!=null){if(a>b||b>c)throw A.d(A.bt(b,a,c,"end",null))
return b}return c},
ep(a,b){return a},
cu(a,b,c,d){return new A.bj(b,!0,a,d,"Index out of range")},
cC(a){return new A.aX(a)},
et(a){return new A.aU(a)},
G(a){return new A.bg(a)},
eh(a,b,c){var t,s
if(A.cM(a)){if(b==="("&&c===")")return"(...)"
return b+"..."+c}t=A.n([],u.s)
B.a.m($.y,a)
try{A.fm(a,t)}finally{if(0>=$.y.length)return A.e($.y,-1)
$.y.pop()}s=A.dd(b,u.U.a(t),", ")+c
return s.charCodeAt(0)==0?s:s},
d3(a,b,c){var t,s
if(A.cM(a))return b+"..."+c
t=new A.ao(b)
B.a.m($.y,a)
try{s=t
s.a=A.dd(s.a,a,", ")}finally{if(0>=$.y.length)return A.e($.y,-1)
$.y.pop()}t.a+=c
s=t.a
return s.charCodeAt(0)==0?s:s},
fm(a,b){var t,s,r,q,p,o,n,m=a.gl(a),l=0,k=0
for(;;){if(!(l<80||k<3))break
if(!m.j())return
t=A.a(m.gk())
B.a.m(b,t)
l+=t.length+2;++k}if(!m.j()){if(k<=5)return
if(0>=b.length)return A.e(b,-1)
s=b.pop()
if(0>=b.length)return A.e(b,-1)
r=b.pop()}else{q=m.gk();++k
if(!m.j()){if(k<=4){B.a.m(b,A.a(q))
return}s=A.a(q)
if(0>=b.length)return A.e(b,-1)
r=b.pop()
l+=s.length+2}else{p=m.gk();++k
for(;m.j();q=p,p=o){o=m.gk();++k
if(k>100){for(;;){if(!(l>75&&k>3))break
if(0>=b.length)return A.e(b,-1)
l-=b.pop().length+2;--k}B.a.m(b,"...")
return}}r=A.a(q)
s=A.a(p)
l+=s.length+r.length+4}}if(k>b.length+2){l+=5
n="..."}else n=null
for(;;){if(!(l>80&&b.length>3))break
if(0>=b.length)return A.e(b,-1)
l-=b.pop().length+2
if(n==null){l+=5
n="..."}}if(n!=null)B.a.m(b,n)
B.a.m(b,r)
B.a.m(b,s)},
c_:function c_(){},
j:function j(){},
bc:function bc(a){this.a=a},
aW:function aW(){},
Z:function Z(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
aP:function aP(a,b,c,d,e,f){var _=this
_.e=a
_.f=b
_.a=c
_.b=d
_.c=e
_.d=f},
bj:function bj(a,b,c,d,e){var _=this
_.f=a
_.a=b
_.b=c
_.c=d
_.d=e},
aX:function aX(a){this.a=a},
aU:function aU(a){this.a=a},
bg:function bg(a){this.a=a},
aT:function aT(){},
bN:function bN(a,b){this.a=a
this.b=b},
b:function b(){},
u:function u(a,b,c){this.a=a
this.b=b
this.$ti=c},
aL:function aL(){},
h:function h(){},
ao:function ao(a){this.a=a},
fK(a){var t,s,r,q,p,o,n,m=A.z(a),l=B.b.M(m,A.A("\\s+")),k=A.F(l),j=k.h("S<1>"),i=A.cz(new A.S(l,k.h("r(1)").a(new A.cd()),j),j.h("b.E"))
for(t=null,s=0,r=0;r<11;++r){q=B.a5[r]
for(l=q.f,k=l.length,p=0,o=0;o<k;++o){n=A.z(l[o])
if(B.b.p(m,n))p+=2*n.length
else{j=n.length
if(j>=4&&B.a.K(i,new A.ce(n)))p+=j}}if(p>s){s=p
t=q}}return s>=6?t:null},
t:function t(a,b,c,d){var _=this
_.a=a
_.b=b
_.d=c
_.f=d},
cd:function cd(){},
ce:function ce(a){this.a=a},
z(a){var t=new A.aK(A.n(A.p(a).split(""),u.s),u.W.a(new A.ci()),u.e).aN(0),s=A.A("[\u064b-\u065f\u0670]")
t=A.ad(t.toLowerCase(),s,"")
t=A.ad(t,"\u064a","\u06cc")
t=A.ad(t,"\u0643","\u06a9")
t=A.ad(t,"\u0624","\u0648")
s=A.A("[\u06be\u06c1\u06c3\u0629]")
t=A.ad(t,s,"\u06c1")
s=A.A("[\u06d2\u06d3]")
t=A.ad(t,s,"\u06d2")
s=A.A("[\u060c\u061b\u061f\u06d4]")
t=A.ad(t,s," ")
s=A.A("[^\\w\\s\u0600-\u06ff]")
return A.ad(t,s," ")},
fL(a,b){var t={},s=A.z(a),r=B.b.M(s,A.A("\\s+")),q=A.F(r),p=q.h("S<1>"),o=A.cz(new A.S(r,q.h("r(1)").a(new A.cg()),p),p.h("b.E"))
t.a=null
t.b=0
B.au.G(0,new A.ch(t,b,s,o))
return t.a},
cN(a,b){var t,s,r,q,p,o,n=a.length,m=b.length
if(Math.abs(n-m)>1)return!1
t=n<m
s=n>m
r=0
q=0
p=0
for(;;){if(!(r<n&&q<m))break
if(!(r<n))return A.e(a,r)
o=a[r]
if(!(q<m))return A.e(b,q)
if(o===b[q]){++r;++q}else{++p
if(p>1)return!1
if(s)++r
else{++q
r=t?r:r+1}}}return p+(n-r)+(m-q)<=1},
dK(a){var t=B.b.M(A.z(a),A.A("\\s+")),s=A.en(t,A.F(t).c)
t=$.e4()
if(s.K(0,t.gaj(t)))return B.aJ
t=$.e0()
if(s.K(0,t.gaj(t)))return B.aI
return null},
f:function f(a,b){this.a=a
this.b=b},
ci:function ci(){},
bO:function bO(a,b){this.a=a
this.b=b},
cg:function cg(){},
ch:function ch(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
cf:function cf(a){this.a=a},
br:function br(a,b){this.a=a
this.b=b},
b7(a){var t
if(a==null)t=""
else t=a===B.c.a4(a)?""+B.c.a5(a):A.a(a)
return t},
fI(){var t,s,r="Attempting to rewrap a JS function.",q=v.G,p=new A.cb()
if(typeof p=="function")A.cm(A.bM(r))
t=function(a,b){return function(c){return a(b,c,arguments.length)}}(A.f_,p)
s=$.cO()
t[s]=p
q.zlUnderstand=t
p=new A.cc()
if(typeof p=="function")A.cm(A.bM(r))
t=function(a,b){return function(c,d,e){return a(b,c,d,e,arguments.length)}}(A.f0,p)
t[s]=p
q.zlCheck=t},
cb:function cb(){},
cc:function cc(){},
fu(a){var t,s=null,r=u.O,q=u.A
r=B.b.M(A.z(A.cl(A.cl(A.cl(A.cl(a,A.A("(\\d),(\\d{3})"),q.a(r.a(new A.c6())),s),A.A("[\u0660-\u0669\u06f0-\u06f9]"),q.a(r.a(new A.c7())),s),A.A("(\\d)(\\D)"),q.a(r.a(new A.c8())),s),A.A("(\\D)(\\d)"),q.a(r.a(new A.c9())),s)),A.A("\\s+"))
q=A.F(r)
t=q.h("S<1>")
r=A.cz(new A.S(r,q.h("r(1)").a(new A.ca()),t),t.h("b.E"))
return r},
f3(a){var t,s,r,q,p,o,n,m,l,k,j,i,h,g=A.n([],u.E)
for(t=0;t<a.length;){for(s=t,r=0,q=0,p=!1,o=!1,n=!1;m=a.length,s<m;++s,p=!0){if(!(s>=0))return A.e(a,s)
l=a[s]
k=A.aO(l)
if(k!=null){if(p&&!n)break
q+=k
n=!1}else if(l===$.e1()){if(p)break
o=!0
continue}else{m=$.ae()
j=m.t(l)
if(j){i=!1
if($.ba().t(l))if(s>0){i=s-1
if(!(i<a.length))return A.e(a,i)
h=a[i]
if(!(m.t(h)||$.af().t(h)||A.aO(h)!=null)){h=$.b9()
if(!(i<a.length))return A.e(a,i)
i=h.p(0,a[i])}else i=!0}if(i)break
if(p&&!n&&!o)break
m=m.q(0,l)
m.toString
q+=m+(o?0.5:0)
o=!1}else{m=$.af()
if(m.t(l))i=p||q>0
else i=!1
if(i){m=m.q(0,l)
m.toString
if(m===100)q=(q===0?1:q)*100
else{r+=(q===0?1:q)*m
q=0}}else{if(m.t(l)&&!p){m=m.q(0,l)
m.toString}else break
q=m}}n=!j}}if(p&&s>t&&r+q>0){B.a.m(g,new A.bE(t,s,r+q))
t=s}else t=s===t?s+1:s}return g},
E(a,b,c,d){var t=b<0?0:b
for(;;){if(!(t<c&&t<a.length))break
if(!(t<a.length))return A.e(a,t)
if(d.p(0,a[t]))return!0;++t}return!1},
fg(a){return $.ae().t(a)||$.af().t(a)||A.aO(a)!=null},
dz(a){return A.fg(a)||$.ba().t(a)||$.b9().p(0,a)||$.cn().p(0,a)||$.cs().p(0,a)||$.cU().t(a)||$.cS().p(0,a)},
cK(a,b){var t,s,r,q
if(a.length<3)return null
t=A.n([],u.v)
for(s=new A.L(b,A.i(b).h("L<1,2>")).gl(0);s.j();){r=s.d
q=r.a
if(q.length>=4&&A.cN(a,q))t.push(r)}return t.length!==0&&B.a.aK(t,new A.c5(t))?B.a.ga0(t).a:null},
fo(a){var t,s,r,q,p,o,n,m,l,k,j,i,h,g,f=A.n([],u.s)
for(t=a.length,s=0;s<a.length;a.length===t||(0,A.au)(a),++s){r=a[s]
if(A.dz(r)){B.a.m(f,r)
continue}p=$.ba()
p=new A.M(p,p.r,p.e,A.i(p).h("M<1>"))
o=r.length
for(;;){q=!0
if(!p.j()){q=!1
break}A:{n=p.d
m=n.length
if(o<=m)break A
if(B.b.aI(r,n)){l=B.b.D(r,0,o-m)
k=$.b9().p(0,l)||$.ae().t(l)||$.af().t(l)||A.aO(l)!=null?l:A.cK(l,$.ae())
if(k!=null){B.a.m(f,k)
B.a.m(f,n)
break}}j=!1
if(B.b.ap(r,n))if(f.length!==0){j=B.a.gaO(f)
j=($.ae().t(j)||$.af().t(j)||A.aO(j)!=null)&&o-m>=4}if(j){B.a.m(f,n)
B.a.m(f,B.b.N(r,m))
break}}}if(!q)B.a.m(f,r)}for(i=0;i<f.length;++i){if(A.dz(f[i]))continue
if(!(i<f.length))return A.e(f,i)
h=A.cK(f[i],$.cU())
if(h==null){t=i+1
p=f.length
g=t<p?f[t]:""
if(i>0){t=i-1
if(!(t<p))return A.e(f,t)
t=f[t]
t=$.ae().t(t)||$.af().t(t)||A.aO(t)!=null}else t=!1
if(t||$.af().t(g)||$.ba().t(g)||$.cr().p(0,g)||$.cn().p(0,g)||$.cs().p(0,g)){if(!(i<f.length))return A.e(f,i)
t=A.cK(f[i],$.ae())
h=t}else h=null}if(h!=null)B.a.u(f,i,h)}return f},
ck(a){var t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=A.fo(A.fu(a)),d=new A.bT()
for(t=e.length,s=0;s<e.length;e.length===t||(0,A.au)(e),++s){r=e[s]
q=$.cP().q(0,r)
if(q!=null)d.x=q}for(t=A.f3(e),p=t.length,s=0;s<t.length;t.length===p||(0,A.au)(t),++s){o=t[s]
n=o.b
m=e.length
l=n<m?e[n]:""
k=n+1
j=k<m?e[k]:""
if($.cr().p(0,l)){if($.b9().p(0,j)){n+=2
i=n<e.length?e[n]:""}else i=j
if(d.d==null)d.d=$.e6().q(0,i)
A.dt(d,e,o)
continue}m=$.ba()
if(m.t(l)){h=o.a
if(h>0){g=$.b9();--h
if(!(h<e.length))return A.e(e,h)
h=g.p(0,e[h])}else h=!1
if(h)continue
m=m.q(0,l)
m.toString
f=o.c*m
m=n+2
if(A.E(e,k,m,$.cQ())&&A.E(e,m,n+4,$.cR()))d.f=f
else if(d.e==null)d.e=f
continue}if($.cn().p(0,l))d.r=B.c.am(o.c)
else if($.cs().p(0,l))d.r=B.c.am(o.c*7)
else{m=o.a
k=$.cT()
if(A.E(e,m-5,m,k)||A.E(e,n,n+2,k))d.w=o.c
else{if(A.E(e,n,n+2,$.cQ())&&A.E(e,n,n+3,$.cR())&&A.E(e,n,n+5,$.e3()))n=o.c>=100||A.E(e,m-6,m,$.cq())
else n=!1
if(n)d.a=o.c
else if(A.E(e,m-6,m,$.cq()))A.dt(d,e,o)}}}return d},
dt(a,b,c){var t,s=c.a,r=s-6
if(A.E(b,r,s,$.co()))a.c=c.c
else if(A.E(b,r,s,$.cp()))a.b=c.c
else{t=c.c
if(A.E(b,r,s,$.cS()))a.a=t
else a.b=t}},
b8(a){return a===B.c.a4(a)?B.d.i(B.c.a5(a)):B.c.aP(a,1)},
fJ(a){var t,s,r,q,p,o=a.d
A:{if("kg"===o){t="\u0641\u06cc \u06a9\u0644\u0648"
break A}if("ton"===o){t="\u0641\u06cc \u0679\u0646"
break A}t="\u0641\u06cc \u0645\u0646"
break A}s=B.ay.q(0,a.x)
r=A.n([],u.s)
q=a.e
if(q!=null){q=A.b8(q/40)
p=s!=null?" "+s:""
r.push(q+" \u0645\u0646"+p)}else if(s!=null)r.push(s)
q=a.a
if(q!=null)r.push("\u06a9\u0645 \u0627\u0632 \u06a9\u0645 \u0642\u06cc\u0645\u062a "+A.b8(q)+" \u0631\u0648\u067e\u06d2 "+t)
q=a.b
if(q!=null)r.push("\u062a\u0631\u062c\u06cc\u062d\u06cc \u0642\u06cc\u0645\u062a "+A.b8(q)+" \u0631\u0648\u067e\u06d2 "+t)
q=a.c
if(q!=null)r.push("\u062c\u0648\u0627\u0628\u06cc \u067e\u06cc\u0634\u06a9\u0634 "+A.b8(q)+" \u0631\u0648\u067e\u06d2 "+t)
t=a.f
if(t!=null)r.push("\u06a9\u0645 \u0627\u0632 \u06a9\u0645 \u0622\u0631\u0688\u0631 "+A.b8(t/40)+" \u0645\u0646")
t=a.r
if(t!=null)r.push("\u0622\u062e\u0631\u06cc \u062a\u0627\u0631\u06cc\u062e "+A.a(t)+" \u062f\u0646")
t=a.w
if(t!=null)r.push("\u062e\u0631\u06cc\u062f\u0627\u0631 \u06a9\u0627 \u06a9\u0645 \u0627\u0632 \u06a9\u0645 \u0633\u06a9\u0648\u0631 "+A.b8(t))
return r.length===0?"":B.a.R(r,"\u060c ")+"\u06d4"},
bT:function bT(){var _=this
_.x=_.w=_.r=_.f=_.e=_.d=_.c=_.b=_.a=null},
bE:function bE(a,b,c){this.a=a
this.b=b
this.c=c},
c6:function c6(){},
c7:function c7(){},
c8:function c8(){},
c9:function c9(){},
ca:function ca(){},
c5:function c5(a){this.a=a},
b6(a){var t
if(a==null)t=""
else t=a===B.c.a4(a)?""+B.c.a5(a):A.a(a)
return t},
fx(a,b){var t,s,r,q,p,o,n,m,l,k,j,i
switch(a){case"listing":t=A.ck(b)
s=A.b6(t.e)
r=A.b6(t.a)
q=A.b6(t.b)
p=A.b6(t.c)
o=t.d
if(o==null)o=""
n=t.r
n=n==null?null:B.d.i(n)
if(n==null)n=""
m=A.b6(t.f)
l=A.b6(t.w)
k=t.x
if(k==null)k=""
j=u.N
return A.a3(["qtyKg",s,"reserve",r,"preferred",q,"counter",p,"unit",o,"days",n,"minOrderKg",m,"score",l,"crop",k],j,j)
case"offer":s=A.dK(b)
s=s==null?null:s.b
if(s==null)s="none"
r=u.N
return A.a3(["reply",s],r,r)
default:i=A.dN(b,B.k)
s=i.gah()
r=i.c
if(r==null)r=""
q=i.e
q=q==null?null:q.a
if(q==null)q=""
p=u.N
return A.a3(["action",s,"crop",r,"faq",q],p,p)}},
fN(a){var t,s,r,q,p,o,n=u.N
n=A.a2(n,n)
for(t=u.s,s=A.n(a.split(";"),t),r=u.h.a(new A.cj()),s=new J.J(s,s.length,u.Q),r=new A.a4(s,r,u.z),q=u.p;r.j();){p=s.d
if(p==null)p=A.p(p)
o=B.b.a6(B.a.ga0(p.split("=")))
p=A.n(p.split("="),t)
n.u(0,o,B.b.a6(new A.aV(p,1,null,q).R(0,"=")))}return n},
fM(a,b,c){var t,s,r,q=A.fx(a,c),p=A.a2(u.N,u.u)
for(t=A.fN(b),t=new A.L(t,A.i(t).h("L<1,2>")).gl(0);t.j();){s=t.d
r=s.a
if(q.q(0,r)!==s.b)p.u(0,r,q.q(0,r))}return p},
cj:function cj(){},
dN(a,b){var t,s,r,q=null,p=A.fL(a,b)
if(p==null)return new A.a_(q,!1,q,A.fK(a))
t=p.a
if(t===B.i){s=A.ck(a)
if(s.e!=null)return B.G
return new A.a_(t,p.b,s.x,q)}if(t===B.e||t===B.f){r=p.b
A.ck(a)
return new A.a_(t,r,q,q)}return new A.a_(t,p.b,q,q)},
a_:function a_(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.e=d},
dO(a){return v.mangledGlobalNames[a]},
fR(a){throw A.q(new A.bq("Field '"+a+"' has been assigned during initialization."),new Error())},
f_(a,b,c){u.Z.a(a)
if(A.b5(c)>=1)return a.$1(b)
return a.$0()},
f0(a,b,c,d,e){u.Z.a(a)
A.b5(e)
if(e>=3)return a.$3(b,c,d)
if(e===2)return a.$2(b,c)
if(e===1)return a.$1(b)
return a.$0()}},B={}
var w=[A,J,B]
var $={}
A.cv.prototype={}
J.bk.prototype={
L(a,b){return a===b},
gB(a){return A.aN(a)},
i(a){return"Instance of '"+A.bs(a)+"'"},
gH(a){return A.ar(A.cI(this))}}
J.bm.prototype={
i(a){return String(a)},
gB(a){return a?519018:218159},
gH(a){return A.ar(u.y)},
$iQ:1,
$ir:1}
J.aB.prototype={
L(a,b){return null==b},
i(a){return"null"},
gB(a){return 0},
$iQ:1}
J.am.prototype={$iak:1}
J.V.prototype={
gB(a){return 0},
i(a){return String(a)}}
J.bX.prototype={}
J.X.prototype={}
J.aD.prototype={
i(a){var t=a[$.dQ()]
if(t==null)t=a[$.cO()]
if(t==null)return this.aq(a)
return"JavaScript function for "+J.bb(t)},
$iaj:1}
J.m.prototype={
m(a,b){A.F(a).c.a(b)
a.$flags&1&&A.dM(a,29)
a.push(b)},
R(a,b){var t,s=A.d9(a.length,"",!1,u.N)
for(t=0;t<a.length;++t)this.u(s,t,A.a(a[t]))
return s.join(b)},
E(a,b){if(!(b<a.length))return A.e(a,b)
return a[b]},
ga0(a){if(a.length>0)return a[0]
throw A.d(A.d2())},
gaO(a){var t=a.length
if(t>0)return a[t-1]
throw A.d(A.d2())},
K(a,b){var t,s
A.F(a).h("r(1)").a(b)
t=a.length
for(s=0;s<t;++s){if(b.$1(a[s]))return!0
if(a.length!==t)throw A.d(A.G(a))}return!1},
aK(a,b){var t,s
A.F(a).h("r(1)").a(b)
t=a.length
for(s=0;s<t;++s){if(!b.$1(a[s]))return!1
if(a.length!==t)throw A.d(A.G(a))}return!0},
i(a){return A.d3(a,"[","]")},
gl(a){return new J.J(a,a.length,A.F(a).h("J<1>"))},
gB(a){return A.aN(a)},
gn(a){return a.length},
u(a,b,c){var t
A.F(a).c.a(c)
a.$flags&2&&A.dM(a)
t=a.length
if(b>=t)throw A.d(A.dE(a,b))
a[b]=c},
$ib:1,
$iN:1}
J.bl.prototype={
aQ(a){var t,s,r
if(!Array.isArray(a))return null
t=a.$flags|0
if((t&4)!==0)s="const, "
else if((t&2)!==0)s="unmodifiable, "
else s=(t&1)!==0?"fixed, ":""
r="Instance of '"+A.bs(a)+"'"
if(s==="")return r
return r+" ("+s+"length: "+a.length+")"}}
J.bP.prototype={}
J.J.prototype={
gk(){var t=this.d
return t==null?this.$ti.c.a(t):t},
j(){var t,s=this,r=s.a,q=r.length
if(s.b!==q){r=A.au(r)
throw A.d(r)}t=s.c
if(t>=q){s.d=null
return!1}s.d=r[t]
s.c=t+1
return!0},
$ik:1}
J.aC.prototype={
a5(a){var t
if(a>=-2147483648&&a<=2147483647)return a|0
if(isFinite(a)){t=a<0?Math.ceil(a):Math.floor(a)
return t+0}throw A.d(A.cC(""+a+".toInt()"))},
am(a){if(a>0){if(a!==1/0)return Math.round(a)}else if(a>-1/0)return 0-Math.round(0-a)
throw A.d(A.cC(""+a+".round()"))},
a4(a){if(a<0)return-Math.round(-a)
else return Math.round(a)},
aP(a,b){var t,s
if(b>20)throw A.d(A.bt(b,0,20,"fractionDigits",null))
t=a.toFixed(b)
if(a===0)s=1/a<0
else s=!1
if(s)return"-"+t
return t},
i(a){if(a===0&&1/a<0)return"-0.0"
else return""+a},
gB(a){var t,s,r,q,p=a|0
if(a===p)return p&536870911
t=Math.abs(a)
s=Math.log(t)/0.6931471805599453|0
r=Math.pow(2,s)
q=t<1?t/r:r/t
return((q*9007199254740992|0)+(q*3542243181176521|0))*599197+s*1259&536870911},
ag(a,b){var t
if(a>0)t=this.aE(a,b)
else{t=b>31?31:b
t=a>>t>>>0}return t},
aE(a,b){return b>31?0:a>>>b},
gH(a){return A.ar(u.H)},
$ia8:1,
$iab:1}
J.aA.prototype={
gH(a){return A.ar(u.S)},
$iQ:1,
$ibJ:1}
J.bn.prototype={
gH(a){return A.ar(u.i)},
$iQ:1}
J.a0.prototype={
a_(a,b){return new A.bF(b,a,0)},
aI(a,b){var t=b.length,s=a.length
if(t>s)return!1
return b===this.N(a,s-t)},
M(a,b){var t
if(typeof b=="string")return A.n(a.split(b),u.s)
else{if(b instanceof A.al){t=b.e
t=!(t==null?b.e=b.au():t)}else t=!1
if(t)return A.n(a.split(b.b),u.s)
else return this.aw(a,b)}},
aw(a,b){var t,s,r,q,p,o,n=A.n([],u.s)
for(t=J.cV(b,a),t=t.gl(t),s=0,r=1;t.j();){q=t.gk()
p=q.gT()
o=q.gO()
r=o-p
if(r===0&&s===p)continue
B.a.m(n,this.D(a,s,p))
s=o}if(s<a.length||r>0)B.a.m(n,this.N(a,s))
return n},
ap(a,b){var t=b.length
if(t>a.length)return!1
return b===a.substring(0,t)},
D(a,b,c){return a.substring(b,A.eq(b,c,a.length))},
N(a,b){return this.D(a,b,null)},
a6(a){var t,s,r,q=a.trim(),p=q.length
if(p===0)return q
if(0>=p)return A.e(q,0)
if(q.charCodeAt(0)===133){t=J.el(q,1)
if(t===p)return""}else t=0
s=p-1
if(!(s>=0))return A.e(q,s)
r=q.charCodeAt(s)===133?J.em(q,s):p
if(t===0&&r===p)return q
return q.substring(t,r)},
p(a,b){return A.fO(a,b,0)},
i(a){return a},
gB(a){var t,s,r
for(t=a.length,s=0,r=0;r<t;++r){s=s+a.charCodeAt(r)&536870911
s=s+((s&524287)<<10)&536870911
s^=s>>6}s=s+((s&67108863)<<3)&536870911
s^=s>>11
return s+((s&16383)<<15)&536870911},
gH(a){return A.ar(u.N)},
gn(a){return a.length},
$iQ:1,
$ibW:1,
$ic:1}
A.bq.prototype={
i(a){return"LateInitializationError: "+this.a}}
A.aw.prototype={}
A.O.prototype={
gl(a){var t=this
return new A.aH(t,t.gn(t),A.i(t).h("aH<O.E>"))},
R(a,b){var t,s,r,q=this,p=q.gn(q)
if(b.length!==0){if(p===0)return""
t=A.a(q.E(0,0))
if(p!==q.gn(q))throw A.d(A.G(q))
for(s=t,r=1;r<p;++r){s=s+b+A.a(q.E(0,r))
if(p!==q.gn(q))throw A.d(A.G(q))}return s.charCodeAt(0)==0?s:s}else{for(r=0,s="";r<p;++r){s+=A.a(q.E(0,r))
if(p!==q.gn(q))throw A.d(A.G(q))}return s.charCodeAt(0)==0?s:s}},
aN(a){return this.R(0,"")}}
A.aV.prototype={
gaz(){var t=this.a.length
return t},
gaF(){var t=this.a.length,s=this.b
if(s>t)return t
return s},
gn(a){var t=this.a.length,s=this.b
if(s>=t)return 0
return t-s},
E(a,b){var t=this,s=t.gaF()+b,r=t.gaz()
if(s>=r)throw A.d(A.cu(b,t.gn(0),t,"index"))
r=t.a
if(!(s<r.length))return A.e(r,s)
return r[s]}}
A.aH.prototype={
gk(){var t=this.d
return t==null?this.$ti.c.a(t):t},
j(){var t,s=this,r=s.a,q=r.gn(r)
if(s.b!==q)throw A.d(A.G(r))
t=s.c
if(t>=q){s.d=null
return!1}s.d=r.E(0,t);++s.c
return!0},
$ik:1}
A.aI.prototype={
gl(a){var t=this.a
return new A.aJ(t.gl(t),this.b,A.i(this).h("aJ<1,2>"))},
gn(a){var t=this.a
return t.gn(t)}}
A.ax.prototype={}
A.aJ.prototype={
j(){var t=this,s=t.b
if(s.j()){t.a=t.c.$1(s.gk())
return!0}t.a=null
return!1},
gk(){var t=this.a
return t==null?this.$ti.y[1].a(t):t},
$ik:1}
A.aK.prototype={
gn(a){return J.ct(this.a)},
E(a,b){return this.b.$1(J.e7(this.a,b))}}
A.S.prototype={
gl(a){var t=this.a
return new A.a4(new J.J(t,t.length,A.F(t).h("J<1>")),this.b,this.$ti.h("a4<1>"))}}
A.a4.prototype={
j(){var t,s,r,q
for(t=this.a,s=this.b,r=t.$ti.c;t.j();){q=t.d
if(s.$1(q==null?r.a(q):q))return!0}return!1},
gk(){var t=this.a,s=t.d
return s==null?t.$ti.c.a(s):s},
$ik:1}
A.ah.prototype={
ga3(a){return this.gn(this)===0},
i(a){return A.cA(this)},
gF(){return new A.ap(this.aJ(),A.i(this).h("ap<u<1,2>>"))},
aJ(){var t=this
return function(){var s=0,r=1,q=[],p,o,n,m,l
return function $async$gF(a,b,c){if(b===1){q.push(c)
s=r}for(;;)switch(s){case 0:p=t.gal(),p=p.gl(p),o=A.i(t),n=o.y[1],o=o.h("u<1,2>")
case 2:if(!p.j()){s=3
break}m=p.gk()
l=t.q(0,m)
s=4
return a.b=new A.u(m,l==null?n.a(l):l,o),1
case 4:s=2
break
case 3:return 0
case 1:return a.c=q.at(-1),3}}}},
$iW:1}
A.C.prototype={
gn(a){return this.b.length},
gad(){var t=this.$keys
if(t==null){t=Object.keys(this.a)
this.$keys=t}return t},
t(a){if(typeof a!="string")return!1
if("__proto__"===a)return!1
return this.a.hasOwnProperty(a)},
q(a,b){if(!this.t(b))return null
return this.b[this.a[b]]},
G(a,b){var t,s,r,q
this.$ti.h("~(1,2)").a(b)
t=this.gad()
s=this.b
for(r=t.length,q=0;q<r;++q)b.$2(t[q],s[q])},
gal(){return new A.aZ(this.gad(),this.$ti.h("aZ<1>"))}}
A.aZ.prototype={
gn(a){return this.a.length},
gl(a){var t=this.a
return new A.T(t,t.length,this.$ti.h("T<1>"))}}
A.T.prototype={
gk(){var t=this.d
return t==null?this.$ti.c.a(t):t},
j(){var t=this,s=t.c
if(s>=t.b){t.d=null
return!1}t.d=t.a[s]
t.c=s+1
return!0},
$ik:1}
A.ay.prototype={
I(){var t=this,s=t.$map
if(s==null){s=new A.a1(t.$ti.h("a1<1,2>"))
A.dG(t.a,s)
t.$map=s}return s},
q(a,b){return this.I().q(0,b)},
G(a,b){this.$ti.h("~(1,2)").a(b)
this.I().G(0,b)},
gal(){var t=this.I()
return new A.aG(t,A.i(t).h("aG<1>"))},
gn(a){return this.I().a}}
A.ai.prototype={
m(a,b){A.i(this).c.a(b)
A.eg()}}
A.av.prototype={
gn(a){return this.b},
gl(a){var t,s=this,r=s.$keys
if(r==null){r=Object.keys(s.a)
s.$keys=r}t=r
return new A.T(t,t.length,s.$ti.h("T<1>"))},
p(a,b){return!1}}
A.az.prototype={
gn(a){return this.a.length},
gl(a){var t=this.a
return new A.T(t,t.length,this.$ti.h("T<1>"))},
I(){var t,s,r,q,p=this,o=p.$map
if(o==null){o=new A.a1(p.$ti.h("a1<1,1>"))
for(t=p.a,s=t.length,r=0;r<t.length;t.length===s||(0,A.au)(t),++r){q=t[r]
o.u(0,q,q)}p.$map=o}return o},
p(a,b){return this.I().t(b)}}
A.aR.prototype={}
A.bY.prototype={
C(a){var t,s,r=this,q=new RegExp(r.a).exec(a)
if(q==null)return null
t=Object.create(null)
s=r.b
if(s!==-1)t.arguments=q[s+1]
s=r.c
if(s!==-1)t.argumentsExpr=q[s+1]
s=r.d
if(s!==-1)t.expr=q[s+1]
s=r.e
if(s!==-1)t.method=q[s+1]
s=r.f
if(s!==-1)t.receiver=q[s+1]
return t}}
A.aM.prototype={
i(a){return"Null check operator used on a null value"}}
A.bo.prototype={
i(a){var t,s=this,r="NoSuchMethodError: method not found: '",q=s.b
if(q==null)return"NoSuchMethodError: "+s.a
t=s.c
if(t==null)return r+q+"' ("+s.a+")"
return r+q+"' on '"+t+"' ("+s.a+")"}}
A.by.prototype={
i(a){var t=this.a
return t.length===0?"Error":"Error: "+t}}
A.bV.prototype={
i(a){return"Throw of null ('"+(this.a===null?"null":"undefined")+"' from JavaScript)"}}
A.U.prototype={
i(a){var t=this.constructor,s=t==null?null:t.name
return"Closure '"+A.dP(s==null?"unknown":s)+"'"},
$iaj:1,
gaT(){return this},
$C:"$1",
$R:1,
$D:null}
A.be.prototype={$C:"$2",$R:2}
A.bx.prototype={}
A.bv.prototype={
i(a){var t=this.$static_name
if(t==null)return"Closure of unknown static method"
return"Closure '"+A.dP(t)+"'"}}
A.ag.prototype={
L(a,b){if(b==null)return!1
if(this===b)return!0
if(!(b instanceof A.ag))return!1
return this.$_target===b.$_target&&this.a===b.a},
gB(a){return(A.dJ(this.a)^A.aN(this.$_target))>>>0},
i(a){return"Closure '"+this.$_name+"' of "+("Instance of '"+A.bs(this.a)+"'")}}
A.bu.prototype={
i(a){return"RuntimeError: "+this.a}}
A.K.prototype={
gn(a){return this.a},
ga3(a){return this.a===0},
gF(){return new A.L(this,A.i(this).h("L<1,2>"))},
t(a){var t,s
if(typeof a=="string"){t=this.b
if(t==null)return!1
return t[a]!=null}else{s=this.aL(a)
return s}},
aL(a){var t=this.d
if(t==null)return!1
return this.P(this.ac(t,a),a)>=0},
q(a,b){var t,s,r,q,p=null
if(typeof b=="string"){t=this.b
if(t==null)return p
s=t[b]
r=s==null?p:s.b
return r}else if(typeof b=="number"&&(b&0x3fffffff)===b){q=this.c
if(q==null)return p
s=q[b]
r=s==null?p:s.b
return r}else return this.aM(b)},
aM(a){var t,s,r=this.d
if(r==null)return null
t=this.ac(r,a)
s=this.P(t,a)
if(s<0)return null
return t[s].b},
u(a,b,c){var t,s,r,q,p,o,n=this,m=A.i(n)
m.c.a(b)
m.y[1].a(c)
if(typeof b=="string"){t=n.b
n.a7(t==null?n.b=n.Y():t,b,c)}else if(typeof b=="number"&&(b&0x3fffffff)===b){s=n.c
n.a7(s==null?n.c=n.Y():s,b,c)}else{r=n.d
if(r==null)r=n.d=n.Y()
q=n.a1(b)
p=r[q]
if(p==null)r[q]=[n.Z(b,c)]
else{o=n.P(p,b)
if(o>=0)p[o].b=c
else p.push(n.Z(b,c))}}},
G(a,b){var t,s,r=this
A.i(r).h("~(1,2)").a(b)
t=r.e
s=r.r
while(t!=null){b.$2(t.a,t.b)
if(s!==r.r)throw A.d(A.G(r))
t=t.c}},
a7(a,b,c){var t,s=A.i(this)
s.c.a(b)
s.y[1].a(c)
t=a[b]
if(t==null)a[b]=this.Z(b,c)
else t.b=c},
Z(a,b){var t=this,s=A.i(t),r=new A.bS(s.c.a(a),s.y[1].a(b))
if(t.e==null)t.e=t.f=r
else t.f=t.f.c=r;++t.a
t.r=t.r+1&1073741823
return r},
a1(a){return J.bL(a)&1073741823},
ac(a,b){return a[this.a1(b)]},
P(a,b){var t,s
if(a==null)return-1
t=a.length
for(s=0;s<t;++s)if(J.bK(a[s].a,b))return s
return-1},
i(a){return A.cA(this)},
Y(){var t=Object.create(null)
t["<non-identifier-key>"]=t
delete t["<non-identifier-key>"]
return t},
$icx:1}
A.bS.prototype={}
A.aG.prototype={
gn(a){return this.a.a},
gl(a){var t=this.a
return new A.M(t,t.r,t.e,this.$ti.h("M<1>"))}}
A.M.prototype={
gk(){return this.d},
j(){var t,s=this,r=s.a
if(s.b!==r.r)throw A.d(A.G(r))
t=s.c
if(t==null){s.d=null
return!1}else{s.d=t.a
s.c=t.c
return!0}},
$ik:1}
A.L.prototype={
gn(a){return this.a.a},
gl(a){var t=this.a
return new A.aF(t,t.r,t.e,this.$ti.h("aF<1,2>"))}}
A.aF.prototype={
gk(){var t=this.d
t.toString
return t},
j(){var t,s=this,r=s.a
if(s.b!==r.r)throw A.d(A.G(r))
t=s.c
if(t==null){s.d=null
return!1}else{s.d=new A.u(t.a,t.b,s.$ti.h("u<1,2>"))
s.c=t.c
return!0}},
$ik:1}
A.a1.prototype={
a1(a){return A.fy(a)&1073741823},
P(a,b){var t,s
if(a==null)return-1
t=a.length
for(s=0;s<t;++s)if(J.bK(a[s].a,b))return s
return-1}}
A.al.prototype={
i(a){return"RegExp/"+this.a+"/"+this.b.flags},
gae(){var t=this,s=t.c
if(s!=null)return s
s=t.b
return t.c=A.d5(t.a,s.multiline,!s.ignoreCase,s.unicode,s.dotAll,"g")},
au(){var t,s=this.a
if(!B.b.p(s,"("))return!1
t=this.b.unicode?"u":""
return new RegExp("(?:)|"+s,t).exec("").length>1},
a_(a,b){return new A.bz(this,b,0)},
aA(a,b){var t,s=this.gae()
if(s==null)s=A.cH(s)
s.lastIndex=b
t=s.exec(a)
if(t==null)return null
return new A.bD(t)},
$ibW:1,
$ier:1}
A.bD.prototype={
gT(){return this.b.index},
gO(){var t=this.b
return t.index+t[0].length},
q(a,b){var t=this.b
if(!(b<t.length))return A.e(t,b)
return t[b]},
$iH:1,
$iaQ:1}
A.bz.prototype={
gl(a){return new A.aY(this.a,this.b,this.c)}}
A.aY.prototype={
gk(){var t=this.d
return t==null?u.F.a(t):t},
j(){var t,s,r,q,p,o,n=this,m=n.b
if(m==null)return!1
t=n.c
s=m.length
if(t<=s){r=n.a
q=r.aA(m,t)
if(q!=null){n.d=q
p=q.gO()
if(q.b.index===p){t=!1
if(r.b.unicode){r=n.c
o=r+1
if(o<s){if(!(r>=0&&r<s))return A.e(m,r)
r=m.charCodeAt(r)
if(r>=55296&&r<=56319){if(!(o>=0))return A.e(m,o)
t=m.charCodeAt(o)
t=t>=56320&&t<=57343}}}p=(t?p+1:p)+1}n.c=p
return!0}}n.b=n.d=null
return!1},
$ik:1}
A.bw.prototype={
gO(){return this.a+this.c.length},
q(a,b){if(b!==0)throw A.d(A.db(b,null))
return this.c},
$iH:1,
gT(){return this.a}}
A.bF.prototype={
gl(a){return new A.bG(this.a,this.b,this.c)}}
A.bG.prototype={
j(){var t,s,r=this,q=r.c,p=r.b,o=p.length,n=r.a,m=n.length
if(q+o>m){r.d=null
return!1}t=n.indexOf(p,q)
if(t<0){r.c=m+1
r.d=null
return!1}s=t+o
r.d=new A.bw(t,p)
r.c=s===r.c?s+1:s
return!0},
gk(){var t=this.d
t.toString
return t},
$ik:1}
A.D.prototype={
h(a){return A.c3(v.typeUniverse,this,a)},
J(a){return A.eN(v.typeUniverse,this,a)}}
A.bB.prototype={}
A.bH.prototype={
i(a){return A.x(this.a,null)}}
A.bA.prototype={
i(a){return this.a}}
A.b1.prototype={}
A.b0.prototype={
gk(){var t=this.b
return t==null?this.$ti.c.a(t):t},
aD(a,b){var t,s,r
a=A.b5(a)
b=b
t=this.a
for(;;)try{s=t(this,a,b)
return s}catch(r){b=r
a=1}},
j(){var t,s,r,q,p=this,o=null,n=0
for(;;){t=p.d
if(t!=null)try{if(t.j()){p.b=t.gk()
return!0}else p.d=null}catch(s){o=s
n=1
p.d=null}r=p.aD(n,o)
if(1===r)return!0
if(0===r){p.b=null
q=p.e
if(q==null||q.length===0){p.a=A.dj
return!1}if(0>=q.length)return A.e(q,-1)
p.a=q.pop()
n=0
o=null
continue}if(2===r){n=0
o=null
continue}if(3===r){o=p.c
p.c=null
q=p.e
if(q==null||q.length===0){p.b=null
p.a=A.dj
throw o
return!1}if(0>=q.length)return A.e(q,-1)
p.a=q.pop()
n=1
continue}throw A.d(A.et("sync*"))}return!1},
aU(a){var t,s,r=this
if(a instanceof A.ap){t=a.a()
s=r.e
if(s==null)s=r.e=[]
B.a.m(s,r.a)
r.a=t
return 2}else{r.d=J.cW(a)
return 2}},
$ik:1}
A.ap.prototype={
gl(a){return new A.b0(this.a(),this.$ti.h("b0<1>"))}}
A.I.prototype={
aC(){return new A.I(A.i(this).h("I<1>"))},
gl(a){var t=this,s=new A.a5(t,t.r,A.i(t).h("a5<1>"))
s.c=t.e
return s},
gn(a){return this.a},
p(a,b){var t,s
if(typeof b=="string"&&b!=="__proto__"){t=this.b
if(t==null)return!1
return u.g.a(t[b])!=null}else if(typeof b=="number"&&(b&1073741823)===b){s=this.c
if(s==null)return!1
return u.g.a(s[b])!=null}else return this.av(b)},
av(a){var t=this.d
if(t==null)return!1
return this.ab(t[this.a9(a)],a)>=0},
m(a,b){var t,s,r=this
A.i(r).c.a(b)
if(typeof b=="string"&&b!=="__proto__"){t=r.b
return r.a8(t==null?r.b=A.cD():t,b)}else if(typeof b=="number"&&(b&1073741823)===b){s=r.c
return r.a8(s==null?r.c=A.cD():s,b)}else return r.ar(b)},
ar(a){var t,s,r,q=this
A.i(q).c.a(a)
t=q.d
if(t==null)t=q.d=A.cD()
s=q.a9(a)
r=t[s]
if(r==null)t[s]=[q.V(a)]
else{if(q.ab(r,a)>=0)return!1
r.push(q.V(a))}return!0},
a8(a,b){A.i(this).c.a(b)
if(u.g.a(a[b])!=null)return!1
a[b]=this.V(b)
return!0},
aB(){this.r=this.r+1&1073741823},
V(a){var t,s=this,r=new A.bC(A.i(s).c.a(a))
if(s.e==null)s.e=s.f=r
else{t=s.f
t.toString
r.c=t
s.f=t.b=r}++s.a
s.aB()
return r},
a9(a){return J.bL(a)&1073741823},
ab(a,b){var t,s
if(a==null)return-1
t=a.length
for(s=0;s<t;++s)if(J.bK(a[s].a,b))return s
return-1},
$id7:1}
A.bC.prototype={}
A.a5.prototype={
gk(){var t=this.d
return t==null?this.$ti.c.a(t):t},
j(){var t=this,s=t.c,r=t.a
if(t.b!==r.r)throw A.d(A.G(r))
else if(s==null){t.d=null
return!1}else{t.d=t.$ti.h("1?").a(s.a)
t.c=s.b
return!0}},
$ik:1}
A.an.prototype={
G(a,b){var t,s,r,q=this,p=A.i(q)
p.h("~(1,2)").a(b)
for(t=new A.M(q,q.r,q.e,p.h("M<1>")),p=p.y[1];t.j();){s=t.d
r=q.q(0,s)
b.$2(s,r==null?p.a(r):r)}},
gn(a){return this.a},
ga3(a){return this.a===0},
i(a){return A.cA(this)},
$iW:1}
A.bU.prototype={
$2(a,b){var t,s=this.a
if(!s.a)this.b.a+=", "
s.a=!1
s=this.b
t=A.a(a)
s.a=(s.a+=t)+": "
t=A.a(b)
s.a+=t},
$S:3}
A.P.prototype={
ai(a,b){var t
A.i(this).h("b<1>").a(b)
for(t=b.gl(b);t.j();)this.m(0,t.gk())},
v(a,b,c){var t=A.i(this)
return new A.ax(this,t.J(c).h("1(2)").a(b),t.h("@<1>").J(c).h("ax<1,2>"))},
i(a){return A.d3(this,"{","}")},
K(a,b){var t
A.i(this).h("r(1)").a(b)
for(t=this.gl(this);t.j();)if(b.$1(t.gk()))return!0
return!1},
$ib:1,
$iaS:1}
A.b_.prototype={
aG(a){var t,s,r,q=this,p=q.aC()
for(t=A.ex(q,q.r,A.i(q).c),s=t.$ti.c;t.j();){r=t.d
if(r==null)r=s.a(r)
if(!a.p(0,r))p.m(0,r)}return p}}
A.bf.prototype={}
A.bh.prototype={}
A.aE.prototype={
i(a){var t=A.bi(this.a)
return(this.b!=null?"Converting object to an encodable object failed:":"Converting object did not return an encodable object:")+" "+t}}
A.bp.prototype={
i(a){return"Cyclic error in JSON stringify"}}
A.bQ.prototype={
ak(a,b){var t=A.ew(a,this.gaH().b,null)
return t},
gaH(){return B.U}}
A.bR.prototype={}
A.c1.prototype={
ao(a){var t,s,r,q,p,o,n=a.length
for(t=this.c,s=0,r=0;r<n;++r){q=a.charCodeAt(r)
if(q>92){if(q>=55296){p=q&64512
if(p===55296){o=r+1
o=!(o<n&&(a.charCodeAt(o)&64512)===56320)}else o=!1
if(!o)if(p===56320){p=r-1
p=!(p>=0&&(a.charCodeAt(p)&64512)===55296)}else p=!1
else p=!0
if(p){if(r>s)t.a+=B.b.D(a,s,r)
s=r+1
p=A.o(92)
t.a+=p
p=A.o(117)
t.a+=p
p=A.o(100)
t.a+=p
p=q>>>8&15
p=A.o(p<10?48+p:87+p)
t.a+=p
p=q>>>4&15
p=A.o(p<10?48+p:87+p)
t.a+=p
p=q&15
p=A.o(p<10?48+p:87+p)
t.a+=p}}continue}if(q<32){if(r>s)t.a+=B.b.D(a,s,r)
s=r+1
p=A.o(92)
t.a+=p
switch(q){case 8:p=A.o(98)
t.a+=p
break
case 9:p=A.o(116)
t.a+=p
break
case 10:p=A.o(110)
t.a+=p
break
case 12:p=A.o(102)
t.a+=p
break
case 13:p=A.o(114)
t.a+=p
break
default:p=A.o(117)
t.a+=p
p=A.o(48)
t.a=(t.a+=p)+p
p=q>>>4&15
p=A.o(p<10?48+p:87+p)
t.a+=p
p=q&15
p=A.o(p<10?48+p:87+p)
t.a+=p
break}}else if(q===34||q===92){if(r>s)t.a+=B.b.D(a,s,r)
s=r+1
p=A.o(92)
t.a+=p
p=A.o(q)
t.a+=p}}if(s===0)t.a+=a
else if(s<n)t.a+=B.b.D(a,s,n)},
U(a){var t,s,r,q
for(t=this.a,s=t.length,r=0;r<s;++r){q=t[r]
if(a==null?q==null:a===q)throw A.d(new A.bp(a,null))}B.a.m(t,a)},
S(a){var t,s,r,q,p=this
if(p.an(a))return
p.U(a)
try{t=p.b.$1(a)
if(!p.an(t)){r=A.d6(a,null,p.gaf())
throw A.d(r)}r=p.a
if(0>=r.length)return A.e(r,-1)
r.pop()}catch(q){s=A.fT(q)
r=A.d6(a,s,p.gaf())
throw A.d(r)}},
an(a){var t,s,r=this
if(typeof a=="number"){if(!isFinite(a))return!1
r.c.a+=B.c.i(a)
return!0}else if(a===!0){r.c.a+="true"
return!0}else if(a===!1){r.c.a+="false"
return!0}else if(a==null){r.c.a+="null"
return!0}else if(typeof a=="string"){t=r.c
t.a+='"'
r.ao(a)
t.a+='"'
return!0}else if(u.j.b(a)){r.U(a)
r.aR(a)
t=r.a
if(0>=t.length)return A.e(t,-1)
t.pop()
return!0}else if(u.f.b(a)){r.U(a)
s=r.aS(a)
t=r.a
if(0>=t.length)return A.e(t,-1)
t.pop()
return s}else return!1},
aR(a){var t,s,r=this.c
r.a+="["
t=a.length
if(t!==0){if(0>=t)return A.e(a,0)
this.S(a[0])
for(s=1;s<a.length;++s){r.a+=","
this.S(a[s])}}r.a+="]"},
aS(a){var t,s,r,q,p,o,n=this,m={}
if(a.ga3(a)){n.c.a+="{}"
return!0}t=a.gn(a)*2
s=A.d9(t,null,!1,u.X)
r=m.a=0
m.b=!0
a.G(0,new A.c2(m,s))
if(!m.b)return!1
q=n.c
q.a+="{"
for(p='"';r<t;r+=2,p=',"'){q.a+=p
n.ao(A.p(s[r]))
q.a+='":'
o=r+1
if(!(o<t))return A.e(s,o)
n.S(s[o])}q.a+="}"
return!0}}
A.c2.prototype={
$2(a,b){var t,s
if(typeof a!="string")this.a.b=!1
t=this.b
s=this.a
B.a.u(t,s.a++,a)
B.a.u(t,s.a++,b)},
$S:3}
A.c0.prototype={
gaf(){var t=this.c.a
return t.charCodeAt(0)==0?t:t}}
A.c_.prototype={
i(a){return this.aa()}}
A.j.prototype={}
A.bc.prototype={
i(a){var t=this.a
if(t!=null)return"Assertion failed: "+A.bi(t)
return"Assertion failed"}}
A.aW.prototype={}
A.Z.prototype={
gX(){return"Invalid argument"+(!this.a?"(s)":"")},
gW(){return""},
i(a){var t=this,s=t.c,r=s==null?"":" ("+s+")",q=t.d,p=q==null?"":": "+q,o=t.gX()+r+p
if(!t.a)return o
return o+t.gW()+": "+A.bi(t.ga2())},
ga2(){return this.b}}
A.aP.prototype={
ga2(){return A.ds(this.b)},
gX(){return"RangeError"},
gW(){var t,s=this.e,r=this.f
if(s==null)t=r!=null?": Not less than or equal to "+A.a(r):""
else if(r==null)t=": Not greater than or equal to "+A.a(s)
else if(r>s)t=": Not in inclusive range "+A.a(s)+".."+A.a(r)
else t=r<s?": Valid value range is empty":": Only valid value is "+A.a(s)
return t}}
A.bj.prototype={
ga2(){return A.b5(this.b)},
gX(){return"RangeError"},
gW(){if(A.b5(this.b)<0)return": index must not be negative"
var t=this.f
if(t===0)return": no indices are valid"
return": index should be less than "+t},
gn(a){return this.f}}
A.aX.prototype={
i(a){return"Unsupported operation: "+this.a}}
A.aU.prototype={
i(a){return"Bad state: "+this.a}}
A.bg.prototype={
i(a){var t=this.a
if(t==null)return"Concurrent modification during iteration."
return"Concurrent modification during iteration: "+A.bi(t)+"."}}
A.aT.prototype={
i(a){return"Stack Overflow"},
$ij:1}
A.bN.prototype={
i(a){var t=this.a,s=""!==t?"FormatException: "+t:"FormatException",r=this.b
if(r.length>78)r=B.b.D(r,0,75)+"..."
return s+"\n"+r}}
A.b.prototype={
A(a){return A.cy(this,A.i(this).h("b.E"))},
gn(a){var t,s=this.gl(this)
for(t=0;s.j();)++t
return t},
E(a,b){var t,s
A.ep(b,"index")
t=this.gl(this)
for(s=b;t.j();){if(s===0)return t.gk();--s}throw A.d(A.cu(b,b-s,this,"index"))},
i(a){return A.eh(this,"(",")")}}
A.u.prototype={
i(a){return"MapEntry("+A.a(this.a)+": "+A.a(this.b)+")"}}
A.aL.prototype={
gB(a){return A.h.prototype.gB.call(this,0)},
i(a){return"null"}}
A.h.prototype={$ih:1,
L(a,b){return this===b},
gB(a){return A.aN(this)},
i(a){return"Instance of '"+A.bs(this)+"'"},
gH(a){return A.fE(this)},
toString(){return this.i(this)}}
A.ao.prototype={
gn(a){return this.a.length},
i(a){var t=this.a
return t.charCodeAt(0)==0?t:t},
$ieu:1}
A.t.prototype={}
A.cd.prototype={
$1(a){return A.p(a).length!==0},
$S:0}
A.ce.prototype={
$1(a){return A.cN(A.p(a),this.a)},
$S:0}
A.f.prototype={
aa(){return"VoiceIntent."+this.b}}
A.ci.prototype={
$1(a){var t
A.p(a)
t=B.ax.q(0,a)
return t==null?a:t},
$S:2}
A.bO.prototype={}
A.cg.prototype={
$1(a){return A.p(a).length!==0},
$S:0}
A.ch.prototype={
$2(a,b){var t,s,r,q,p,o,n,m,l=this
u.d.a(a)
u.a.a(b)
t=l.b.p(0,a)
if(!t)return
for(t=b.length,s=l.c,r=l.d,q=0,p=!1,o=0;o<b.length;b.length===t||(0,A.au)(b),++o){n=A.z(b[o])
if(B.b.p(s,n)){q=Math.max(q,2*n.length)
p=!0}else{m=n.length
if(m>=4&&B.a.K(r,new A.cf(n)))q=Math.max(q,m)}}t=l.a
if(q>t.b){t.b=q
t.a=new A.bO(a,p)}},
$S:5}
A.cf.prototype={
$1(a){A.p(a)
return!$.e2().p(0,a)&&A.cN(a,this.a)},
$S:0}
A.br.prototype={
aa(){return"OfferReply."+this.b}}
A.cb.prototype={
$1(a){var t,s,r,q,p,o,n,m,l,k,j,i,h,g
A.p(a)
t=A.dN(a,B.k)
s=A.ck(a)
r=A.z(a)
q=t.gah()
p=t.e
if(p==null)p=null
else{o=u.N
o=A.a3(["id",p.a,"question",p.b,"answer",p.d],o,o)
p=o}o=u.N
n=u.X
p=A.a3(["action",q,"exact",t.b,"rateCrop",t.c,"faq",p],o,n)
q=s.x
m=s.e
m=m==null?"":A.b7(m/40)
l=A.b7(s.a)
k=A.b7(s.b)
j=A.b7(s.c)
i=s.d
h=s.r
g=s.f
g=g==null?"":A.b7(g/40)
g=A.a3(["crop",q,"quantityMaund",m,"reservationPrice",l,"preferredPrice",k,"counterPrice",j,"priceUnit",i,"deadlineDays",h,"minOrderMaund",g,"minBuyerScore",A.b7(s.w),"readBack",A.fJ(s)],o,n)
h=A.dK(a)
return B.j.ak(A.a3(["normalized",r,"command",p,"listing",g,"offerReply",h==null?null:h.b],o,n),null)},
$S:2}
A.cc.prototype={
$3(a,b,c){return B.j.ak(A.fM(A.p(a),A.p(b),A.p(c)),null)},
$S:6}
A.bT.prototype={
i(a){var t=this
return"reserve="+A.a(t.a)+" preferred="+A.a(t.b)+" counter="+A.a(t.c)+" unit="+A.a(t.d)+" qtyKg="+A.a(t.e)+" minOrderKg="+A.a(t.f)+" days="+A.a(t.r)+" score="+A.a(t.w)+" crop="+A.a(t.x)}}
A.bE.prototype={}
A.c6.prototype={
$1(a){return A.a(a.q(0,1))+A.a(a.q(0,2))},
$S:1}
A.c7.prototype={
$1(a){var t,s=a.q(0,0)
if(0>=s.length)return A.e(s,0)
t=s.charCodeAt(0)
return""+(t>=1776?t-1776:t-1632)},
$S:1}
A.c8.prototype={
$1(a){return A.a(a.q(0,1))+" "+A.a(a.q(0,2))},
$S:1}
A.c9.prototype={
$1(a){return A.a(a.q(0,1))+" "+A.a(a.q(0,2))},
$S:1}
A.ca.prototype={
$1(a){return A.p(a).length!==0},
$S:0}
A.c5.prototype={
$1(a){return J.bK(u.V.a(a).b,B.a.ga0(this.a).b)},
$S:7}
A.cj.prototype={
$1(a){return B.b.p(A.p(a),"=")},
$S:0}
A.a_.prototype={
gah(){var t=this.a
t=t==null?null:t.b
if(t==null)t=this.e!=null?"faq":"none"
return t}};(function aliases(){var t=J.V.prototype
t.aq=t.i})();(function installTearOffs(){var t=hunkHelpers._instance_1i,s=hunkHelpers._static_1
t(A.I.prototype,"gaj","p",4)
s(A,"fz","f1",8)
s(A,"v","z",2)})();(function inheritance(){var t=hunkHelpers.inherit,s=hunkHelpers.inheritMany
t(A.h,null)
s(A.h,[A.cv,J.bk,A.aR,J.J,A.j,A.b,A.aH,A.aJ,A.a4,A.ah,A.T,A.P,A.bY,A.bV,A.U,A.an,A.bS,A.M,A.aF,A.al,A.bD,A.aY,A.bw,A.bG,A.D,A.bB,A.bH,A.b0,A.bC,A.a5,A.bf,A.bh,A.c1,A.c_,A.aT,A.bN,A.u,A.aL,A.ao,A.t,A.bO,A.bT,A.bE,A.a_])
s(J.bk,[J.bm,J.aB,J.am,J.aC,J.a0])
s(J.am,[J.V,J.m])
s(J.V,[J.bX,J.X,J.aD])
t(J.bl,A.aR)
t(J.bP,J.m)
s(J.aC,[J.aA,J.bn])
s(A.j,[A.bq,A.aW,A.bo,A.by,A.bu,A.bA,A.aE,A.bc,A.Z,A.aX,A.aU,A.bg])
s(A.b,[A.aw,A.aI,A.S,A.aZ,A.bz,A.bF,A.ap])
s(A.aw,[A.O,A.aG,A.L])
s(A.O,[A.aV,A.aK])
t(A.ax,A.aI)
s(A.ah,[A.C,A.ay])
s(A.P,[A.ai,A.b_])
s(A.ai,[A.av,A.az])
t(A.aM,A.aW)
s(A.U,[A.be,A.bx,A.cd,A.ce,A.ci,A.cg,A.cf,A.cb,A.cc,A.c6,A.c7,A.c8,A.c9,A.ca,A.c5,A.cj])
s(A.bx,[A.bv,A.ag])
t(A.K,A.an)
t(A.a1,A.K)
t(A.b1,A.bA)
t(A.I,A.b_)
s(A.be,[A.bU,A.c2,A.ch])
t(A.bp,A.aE)
t(A.bQ,A.bf)
t(A.bR,A.bh)
t(A.c0,A.c1)
s(A.Z,[A.aP,A.bj])
s(A.c_,[A.f,A.br])})()
var v={G:typeof self!="undefined"?self:globalThis,typeUniverse:{eC:new Map(),tR:{},eT:{},tPV:{},sEA:[]},mangledGlobalNames:{bJ:"int",a8:"double",ab:"num",c:"String",r:"bool",aL:"Null",N:"List",h:"Object",W:"Map",ak:"JSObject"},mangledNames:{},types:["r(c)","c(H)","c(c)","~(h?,h?)","r(h?)","~(f,N<c>)","c(c,c,c)","r(u<c,h>)","@(@)"],arrayRti:Symbol("$ti")}
A.eM(v.typeUniverse,JSON.parse('{"aD":"V","bX":"V","X":"V","bm":{"r":[],"Q":[]},"aB":{"Q":[]},"am":{"ak":[]},"V":{"ak":[]},"m":{"N":["1"],"ak":[],"b":["1"]},"bl":{"aR":[]},"bP":{"m":["1"],"N":["1"],"ak":[],"b":["1"]},"J":{"k":["1"]},"aC":{"a8":[],"ab":[]},"aA":{"a8":[],"bJ":[],"ab":[],"Q":[]},"bn":{"a8":[],"ab":[],"Q":[]},"a0":{"c":[],"bW":[],"Q":[]},"bq":{"j":[]},"aw":{"b":["1"]},"O":{"b":["1"]},"aV":{"O":["1"],"b":["1"],"O.E":"1","b.E":"1"},"aH":{"k":["1"]},"aI":{"b":["2"],"b.E":"2"},"ax":{"aI":["1","2"],"b":["2"],"b.E":"2"},"aJ":{"k":["2"]},"aK":{"O":["2"],"b":["2"],"O.E":"2","b.E":"2"},"S":{"b":["1"],"b.E":"1"},"a4":{"k":["1"]},"ah":{"W":["1","2"]},"C":{"ah":["1","2"],"W":["1","2"]},"aZ":{"b":["1"],"b.E":"1"},"T":{"k":["1"]},"ay":{"ah":["1","2"],"W":["1","2"]},"ai":{"P":["1"],"aS":["1"],"b":["1"]},"av":{"ai":["1"],"P":["1"],"aS":["1"],"b":["1"]},"az":{"ai":["1"],"P":["1"],"aS":["1"],"b":["1"]},"aM":{"j":[]},"bo":{"j":[]},"by":{"j":[]},"U":{"aj":[]},"be":{"aj":[]},"bx":{"aj":[]},"bv":{"aj":[]},"ag":{"aj":[]},"bu":{"j":[]},"K":{"an":["1","2"],"cx":["1","2"],"W":["1","2"]},"aG":{"b":["1"],"b.E":"1"},"M":{"k":["1"]},"L":{"b":["u<1,2>"],"b.E":"u<1,2>"},"aF":{"k":["u<1,2>"]},"a1":{"K":["1","2"],"an":["1","2"],"cx":["1","2"],"W":["1","2"]},"al":{"er":[],"bW":[]},"bD":{"aQ":[],"H":[]},"bz":{"b":["aQ"],"b.E":"aQ"},"aY":{"k":["aQ"]},"bw":{"H":[]},"bF":{"b":["H"],"b.E":"H"},"bG":{"k":["H"]},"bA":{"j":[]},"b1":{"j":[]},"b0":{"k":["1"]},"ap":{"b":["1"],"b.E":"1"},"I":{"P":["1"],"d7":["1"],"aS":["1"],"b":["1"]},"a5":{"k":["1"]},"an":{"W":["1","2"]},"P":{"aS":["1"],"b":["1"]},"b_":{"P":["1"],"aS":["1"],"b":["1"]},"aE":{"j":[]},"bp":{"j":[]},"a8":{"ab":[]},"bJ":{"ab":[]},"N":{"b":["1"]},"aQ":{"H":[]},"c":{"bW":[]},"bc":{"j":[]},"aW":{"j":[]},"Z":{"j":[]},"aP":{"j":[]},"bj":{"j":[]},"aX":{"j":[]},"aU":{"j":[]},"bg":{"j":[]},"aT":{"j":[]},"ao":{"eu":[]}}'))
A.eL(v.typeUniverse,JSON.parse('{"aw":1,"b_":1,"bf":2,"bh":2}'))
var u=(function rtii(){var t=A.as
return{Q:t("J<c>"),w:t("C<c,c>"),J:t("C<c,a8>"),C:t("j"),Z:t("aj"),U:t("b<@>"),v:t("m<u<c,h>>"),s:t("m<c>"),E:t("m<bE>"),b:t("m<@>"),T:t("aB"),m:t("ak"),L:t("aD"),a:t("N<c>"),j:t("N<@>"),V:t("u<c,h>"),f:t("W<@,@>"),e:t("aK<c,c>"),P:t("aL"),K:t("h"),M:t("fW"),F:t("aQ"),N:t("c"),O:t("c(H)"),W:t("c(c)"),p:t("aV<c>"),R:t("Q"),o:t("X"),d:t("f"),z:t("a4<c>"),y:t("r"),h:t("r(c)"),i:t("a8"),S:t("bJ"),Y:t("d1<aL>?"),B:t("ak?"),X:t("h?"),u:t("c?"),A:t("c(H)?"),g:t("bC?"),c:t("r?"),I:t("a8?"),t:t("bJ?"),n:t("ab?"),H:t("ab")}})();(function constants(){var t=hunkHelpers.makeConstList
B.S=J.bk.prototype
B.a=J.m.prototype
B.d=J.aA.prototype
B.c=J.aC.prototype
B.b=J.a0.prototype
B.T=J.am.prototype
B.F=function getTagFallback(o) {
  var s = Object.prototype.toString.call(o);
  return s.substring(8, s.length - 1);
}
B.j=new A.bQ()
B.h=new A.f(5,"marketplace")
B.G=new A.a_(B.h,!0,null,null)
B.U=new A.bR(null)
B.X=t(["\u067e\u0627\u0646\u06cc","\u0622\u0628\u067e\u0627\u0634\u06cc","\u0633\u06cc\u0631\u0627\u0628","\u06af\u0646\u062f\u0645","\u06a9\u0646\u06a9"],u.s)
B.I=new A.t("wheat_irrigation","\u06af\u0646\u062f\u0645 \u06a9\u0648 \u067e\u06c1\u0644\u0627 \u067e\u0627\u0646\u06cc \u06a9\u0628 \u0644\u06af\u0627\u0646\u0627 \u0686\u0627\u06c1\u06cc\u06d2\u061f","\u0639\u0627\u0645 \u0637\u0648\u0631 \u067e\u0631 \u06af\u0646\u062f\u0645 \u06a9\u0648 \u067e\u06c1\u0644\u0627 \u067e\u0627\u0646\u06cc \u0628\u0648\u0627\u0626\u06cc \u06a9\u06d2 \u062a\u0642\u0631\u06cc\u0628\u0627\u064b 20 \u0633\u06d2 25 \u062f\u0646 \u0628\u0639\u062f \u062f\u06cc\u0627 \u062c\u0627\u062a\u0627 \u06c1\u06d2\u06d4 \u0627\u0633 \u06a9\u06d2 \u0628\u0639\u062f \u0634\u0627\u062e\u06cc\u06ba \u0646\u06a9\u0644\u0646\u06d2\u060c \u0633\u0679\u06c1 \u0646\u06a9\u0644\u0646\u06d2\u060c \u067e\u06be\u0648\u0644 \u0627\u0648\u0631 \u062f\u0627\u0646\u06c1 \u0628\u0646\u0646\u06d2 \u06a9\u06d2 \u0648\u0642\u062a \u067e\u0627\u0646\u06cc \u062e\u0627\u0635 \u0637\u0648\u0631 \u067e\u0631 \u0636\u0631\u0648\u0631\u06cc \u06c1\u06d2\u06d4 \u0632\u0645\u06cc\u0646 \u0627\u0648\u0631 \u0645\u0648\u0633\u0645 \u06a9\u06d2 \u0645\u0637\u0627\u0628\u0642 \u0645\u0642\u0627\u0645\u06cc \u0645\u0627\u06c1\u0631\u0650 \u0632\u0631\u0627\u0639\u062a \u0633\u06d2 \u0645\u0634\u0648\u0631\u06c1 \u06a9\u0631\u06cc\u06ba\u06d4",B.X)
B.ar=t(["\u0628\u0648\u0627\u0626\u06cc","\u06a9\u0627\u0634\u062a","\u0628\u06cc\u062c","\u06af\u0646\u062f\u0645","\u06a9\u0646\u06a9","sow","sowing","seed","buwai"],u.s)
B.Q=new A.t("wheat_sowing","\u06af\u0646\u062f\u0645 \u06a9\u06cc \u0628\u0648\u0627\u0626\u06cc \u06a9\u0627 \u0628\u06c1\u062a\u0631\u06cc\u0646 \u0648\u0642\u062a \u06a9\u06cc\u0627 \u06c1\u06d2\u061f","\u067e\u0646\u062c\u0627\u0628 \u06a9\u06d2 \u0646\u06c1\u0631\u06cc \u0639\u0644\u0627\u0642\u0648\u06ba \u0645\u06cc\u06ba \u06af\u0646\u062f\u0645 \u06a9\u06cc \u0628\u0648\u0627\u0626\u06cc \u0639\u0645\u0648\u0645\u0627\u064b \u0646\u0648\u0645\u0628\u0631 \u06a9\u06d2 \u0645\u06c1\u06cc\u0646\u06d2 \u0645\u06cc\u06ba \u0628\u06c1\u062a\u0631 \u0631\u06c1\u062a\u06cc \u06c1\u06d2\u06d4 \u062f\u06cc\u0631 \u0633\u06d2 \u0628\u0648\u0627\u0626\u06cc \u06a9\u0631\u0646\u06d2 \u067e\u0631 \u067e\u06cc\u062f\u0627\u0648\u0627\u0631 \u06a9\u0645 \u06c1\u0648 \u0633\u06a9\u062a\u06cc \u06c1\u06d2\u06d4 \u0627\u067e\u0646\u06d2 \u0639\u0644\u0627\u0642\u06d2 \u06a9\u06cc \u062a\u062c\u0648\u06cc\u0632 \u06a9\u0631\u062f\u06c1 \u0642\u0633\u0645 \u0627\u0648\u0631 \u0648\u0642\u062a \u0645\u062d\u06a9\u0645\u06c1 \u0632\u0631\u0627\u0639\u062a \u0633\u06d2 \u0645\u0639\u0644\u0648\u0645 \u06a9\u0631\u06cc\u06ba\u06d4",B.ar)
B.a1=t(["\u06a9\u06be\u0627\u062f","\u06cc\u0648\u0631\u06cc\u0627","\u0688\u06cc \u0627\u06d2 \u067e\u06cc","\u0688\u0627\u0644\u0646\u06cc","\u067e\u0627\u0624\u0646\u06cc"],u.s)
B.O=new A.t("wheat_fertilizer","\u06af\u0646\u062f\u0645 \u06a9\u0648 \u06a9\u06be\u0627\u062f \u06a9\u062a\u0646\u06cc \u0627\u0648\u0631 \u06a9\u0628 \u0688\u0627\u0644\u0646\u06cc \u06c1\u06d2\u061f","\u0641\u0627\u0633\u0641\u0648\u0631\u0633 \u0648\u0627\u0644\u06cc \u06a9\u06be\u0627\u062f (\u062c\u06cc\u0633\u06d2 \u0688\u06cc \u0627\u06d2 \u067e\u06cc) \u0639\u0645\u0648\u0645\u0627\u064b \u0628\u0648\u0627\u0626\u06cc \u06a9\u06d2 \u0648\u0642\u062a \u0688\u0627\u0644\u06cc \u062c\u0627\u062a\u06cc \u06c1\u06d2 \u0627\u0648\u0631 \u0646\u0627\u0626\u0679\u0631\u0648\u062c\u0646 (\u06cc\u0648\u0631\u06cc\u0627) \u06a9\u0648 \u062d\u0635\u0648\u06ba \u0645\u06cc\u06ba \u067e\u06c1\u0644\u06d2 \u0627\u0648\u0631 \u062f\u0648\u0633\u0631\u06d2 \u067e\u0627\u0646\u06cc \u06a9\u06d2 \u0633\u0627\u062a\u06be\u06d4 \u0635\u062d\u06cc\u062d \u0645\u0642\u062f\u0627\u0631 \u06a9\u06d2 \u0644\u06cc\u06d2 \u067e\u06c1\u0644\u06d2 \u0645\u0679\u06cc \u06a9\u0627 \u0679\u06cc\u0633\u0679 \u06a9\u0631\u0648\u0627\u0626\u06cc\u06ba \u2014 \u0627\u06cc\u067e \u0645\u06cc\u06ba \u0645\u0679\u06cc \u06a9\u0627 \u062a\u062c\u0632\u06cc\u06c1 \u0628\u06be\u06cc \u062f\u06cc\u06a9\u06be\u06cc\u06ba\u06d4",B.a1)
B.aq=t(["\u06a9\u0646\u06af\u06cc","\u0632\u0646\u06af","\u0631\u0633\u0679","\u067e\u06cc\u0644\u06cc","\u062f\u06be\u0627\u0631\u06cc\u0627\u06ba","\u062f\u06be\u0628\u06d2"],u.s)
B.K=new A.t("yellow_rust","\u06af\u0646\u062f\u0645 \u067e\u0631 \u067e\u06cc\u0644\u06cc \u06a9\u0646\u06af\u06cc (\u0632\u0631\u062f \u0632\u0646\u06af) \u06c1\u0648 \u062a\u0648 \u06a9\u06cc\u0627 \u06a9\u0631\u06cc\u06ba\u061f","\u067e\u06cc\u0644\u06cc \u06a9\u0646\u06af\u06cc \u0645\u06cc\u06ba \u067e\u062a\u0648\u06ba \u067e\u0631 \u067e\u06cc\u0644\u06d2 \u0631\u0646\u06af \u06a9\u06cc \u062f\u06be\u0627\u0631\u06cc\u0627\u06ba \u0627\u0648\u0631 \u067e\u0627\u0624\u0688\u0631 \u0646\u0638\u0631 \u0622\u062a\u0627 \u06c1\u06d2\u060c \u062e\u0627\u0635 \u0637\u0648\u0631 \u067e\u0631 \u0679\u06be\u0646\u0688\u06d2 \u0627\u0648\u0631 \u0646\u0645 \u0645\u0648\u0633\u0645 \u0645\u06cc\u06ba\u06d4 \u0645\u062a\u0627\u062b\u0631\u06c1 \u06a9\u06be\u06cc\u062a \u06a9\u06cc \u062c\u0644\u062f \u067e\u06c1\u0686\u0627\u0646 \u06a9\u0631\u06cc\u06ba\u060c \u0627\u06af\u0644\u06cc \u0628\u0627\u0631 \u0628\u06cc\u0645\u0627\u0631\u06cc \u06a9\u06d2 \u062e\u0644\u0627\u0641 \u0645\u0632\u0627\u062d\u0645 \u0642\u0633\u0645 \u06a9\u0627\u0634\u062a \u06a9\u0631\u06cc\u06ba\u060c \u0627\u0648\u0631 \u0633\u067e\u0631\u06d2 \u06a9\u06d2 \u0644\u06cc\u06d2 \u0645\u062d\u06a9\u0645\u06c1 \u0632\u0631\u0627\u0639\u062a \u06a9\u06cc \u062a\u062c\u0648\u06cc\u0632 \u06a9\u0631\u062f\u06c1 \u067e\u06be\u067e\u06be\u0648\u0646\u062f \u06a9\u0634 \u062f\u0648\u0627 \u0627\u0633\u062a\u0639\u0645\u0627\u0644 \u06a9\u0631\u06cc\u06ba\u06d4 \u0627\u06cc\u067e \u0645\u06cc\u06ba \u0628\u06cc\u0645\u0627\u0631\u06cc \u06a9\u06cc \u067e\u06c1\u0686\u0627\u0646 \u0633\u06d2 \u062a\u0635\u0648\u06cc\u0631 \u0644\u06d2 \u06a9\u0631 \u062c\u0627\u0646\u0686 \u06a9\u0631\u06cc\u06ba\u06d4",B.aq)
B.a0=t(["\u062a\u06cc\u0644\u0627","\u0627\u06cc\u0641\u0688","\u06a9\u06cc\u0691\u06d2","\u06a9\u06cc\u0691\u0627","\u0633\u0633\u062a"],u.s)
B.R=new A.t("aphids","\u06af\u0646\u062f\u0645 \u067e\u0631 \u0633\u0633\u062a \u062a\u06cc\u0644\u0627 (\u0627\u06cc\u0641\u0688) \u0622 \u062c\u0627\u0626\u06d2 \u062a\u0648 \u06a9\u06cc\u0627 \u06a9\u0631\u06cc\u06ba\u061f","\u0633\u0633\u062a \u062a\u06cc\u0644\u0627 \u0686\u06be\u0648\u0679\u06d2 \u0633\u0628\u0632 \u06cc\u0627 \u06a9\u0627\u0644\u06d2 \u06a9\u06cc\u0691\u06d2 \u06c1\u0648\u062a\u06d2 \u06c1\u06cc\u06ba \u062c\u0648 \u067e\u062a\u0648\u06ba \u0627\u0648\u0631 \u0633\u0679\u0648\u06ba \u06a9\u0627 \u0631\u0633 \u0686\u0648\u0633\u062a\u06d2 \u06c1\u06cc\u06ba\u06d4 \u062a\u06be\u0648\u0691\u06cc \u062a\u0639\u062f\u0627\u062f \u0645\u06cc\u06ba \u0641\u0627\u0626\u062f\u06c1 \u0645\u0646\u062f \u06a9\u06cc\u0691\u06d2 \u0627\u0646\u06c1\u06cc\u06ba \u0642\u0627\u0628\u0648 \u06a9\u0631 \u0644\u06cc\u062a\u06d2 \u06c1\u06cc\u06ba\u060c \u0627\u0633 \u0644\u06cc\u06d2 \u0635\u0631\u0641 \u0632\u06cc\u0627\u062f\u06c1 \u062d\u0645\u0644\u06d2 \u06a9\u06cc \u0635\u0648\u0631\u062a \u0645\u06cc\u06ba \u0645\u0627\u06c1\u0631 \u06a9\u06d2 \u0645\u0634\u0648\u0631\u06d2 \u0633\u06d2 \u0633\u067e\u0631\u06d2 \u06a9\u0631\u06cc\u06ba\u06d4",B.a0)
B.a9=t(["\u0633\u0646\u0688\u06cc","\u06a9\u067e\u0627\u0633","\u06a9\u067e\u0627\u06c1","\u06af\u0644\u0627\u0628\u06cc","\u0679\u06cc\u0646\u0688\u06d2","\u062d\u0645\u0644\u06c1"],u.s)
B.P=new A.t("pink_bollworm","\u06a9\u067e\u0627\u0633 \u067e\u0631 \u06af\u0644\u0627\u0628\u06cc \u0633\u0646\u0688\u06cc \u06a9\u0627 \u062d\u0645\u0644\u06c1 \u06c1\u0648 \u062a\u0648 \u06a9\u06cc\u0627 \u06a9\u0631\u06cc\u06ba\u061f","\u06af\u0644\u0627\u0628\u06cc \u0633\u0646\u0688\u06cc \u0679\u06cc\u0646\u0688\u0648\u06ba \u06a9\u06d2 \u0627\u0646\u062f\u0631 \u0646\u0642\u0635\u0627\u0646 \u06a9\u0631\u062a\u06cc \u06c1\u06d2\u06d4 \u0641\u06cc\u0631\u0648\u0645\u0648\u0646 \u0679\u0631\u06cc\u067e \u0644\u06af\u0627 \u06a9\u0631 \u062d\u0645\u0644\u06d2 \u067e\u0631 \u0646\u0638\u0631 \u0631\u06a9\u06be\u06cc\u06ba\u060c \u067e\u0686\u06be\u0644\u06cc \u0641\u0635\u0644 \u06a9\u06cc \u0686\u06be\u0691\u06cc\u0627\u06ba \u0627\u0648\u0631 \u06af\u0631\u06d2 \u06c1\u0648\u0626\u06d2 \u0679\u06cc\u0646\u0688\u06d2 \u062a\u0644\u0641 \u06a9\u0631\u06cc\u06ba\u060c \u0627\u0648\u0631 \u0633\u067e\u0631\u06d2 \u0645\u062d\u06a9\u0645\u06c1 \u0632\u0631\u0627\u0639\u062a \u06a9\u06cc \u06c1\u062f\u0627\u06cc\u062a \u06a9\u06d2 \u0645\u0637\u0627\u0628\u0642 \u06a9\u0631\u06cc\u06ba\u06d4",B.a9)
B.ag=t(["\u0645\u0679\u06cc","\u0679\u06cc\u0633\u0679","\u062c\u0627\u0646\u0686","\u0646\u0645\u0648\u0646\u06c1","\u0644\u06cc\u0628\u0627\u0631\u0679\u0631\u06cc","\u0632\u0645\u06cc\u0646"],u.s)
B.L=new A.t("soil_test","\u0645\u0679\u06cc \u06a9\u0627 \u0679\u06cc\u0633\u0679 \u06a9\u06cc\u0633\u06d2 \u0627\u0648\u0631 \u06a9\u0628 \u06a9\u0631\u0648\u0627\u0626\u06cc\u06ba\u061f","\u0628\u0648\u0627\u0626\u06cc \u0633\u06d2 \u067e\u06c1\u0644\u06d2 \u06a9\u06be\u06cc\u062a \u06a9\u06d2 \u06a9\u0626\u06cc \u062d\u0635\u0648\u06ba \u0633\u06d2 \u062a\u0642\u0631\u06cc\u0628\u0627\u064b \u0686\u06be \u0627\u0646\u0686 \u06af\u06c1\u0631\u0627\u0626\u06cc \u062a\u06a9 \u0645\u0679\u06cc \u0644\u06cc\u06ba\u060c \u0627\u0633\u06d2 \u0645\u0644\u0627 \u06a9\u0631 \u0627\u06cc\u06a9 \u0646\u0645\u0648\u0646\u06c1 \u0628\u0646\u0627\u0626\u06cc\u06ba \u0627\u0648\u0631 \u0642\u0631\u06cc\u0628\u06cc \u0645\u0679\u06cc \u0679\u06cc\u0633\u0679\u0646\u06af \u0644\u06cc\u0628\u0627\u0631\u0679\u0631\u06cc \u0628\u06be\u06cc\u062c\u06cc\u06ba\u06d4 \u06c1\u0631 \u062f\u0648 \u062a\u06cc\u0646 \u0633\u0627\u0644 \u0628\u0639\u062f \u0679\u06cc\u0633\u0679 \u06a9\u0631\u0648\u0627\u0646\u0627 \u0645\u0641\u06cc\u062f \u06c1\u06d2\u06d4",B.ag)
B.Y=t(["\u0628\u0627\u0631\u0634","\u0645\u0648\u0633\u0645","\u0645\u06cc\u0646\u06c1","\u0628\u0627\u062f\u0644","\u067e\u06cc\u0634\u06af\u0648\u0626\u06cc","weather","rain","forecast","mausam","barish"],u.s)
B.M=new A.t("weather","\u0627\u0633 \u06c1\u0641\u062a\u06d2 \u0628\u0627\u0631\u0634 \u06c1\u0648 \u06af\u06cc\u061f \u0645\u0648\u0633\u0645 \u06a9\u06c1\u0627\u06ba \u062f\u06cc\u06a9\u06be\u0648\u06ba\u061f","\u0645\u0648\u0633\u0645 \u06a9\u06cc \u067e\u06cc\u0634\u06af\u0648\u0626\u06cc \u0627\u06cc\u067e \u06a9\u06cc \u06c1\u0648\u0645 \u0627\u0633\u06a9\u0631\u06cc\u0646 \u067e\u0631 \u0645\u0648\u0633\u0645 \u0648\u0627\u0644\u06d2 \u062d\u0635\u06d2 \u0645\u06cc\u06ba \u062f\u06cc\u06a9\u06be\u06cc\u06ba\u06d4 \u062a\u06cc\u0632 \u0628\u0627\u0631\u0634 \u06a9\u06cc \u067e\u06cc\u0634\u06af\u0648\u0626\u06cc \u06c1\u0648 \u062a\u0648 \u0622\u0628\u067e\u0627\u0634\u06cc \u0631\u0648\u06a9 \u062f\u06cc\u06ba \u0627\u0648\u0631 \u06a9\u0679\u06cc \u06c1\u0648\u0626\u06cc \u0641\u0635\u0644 \u0645\u062d\u0641\u0648\u0638 \u062c\u06af\u06c1 \u0631\u06a9\u06be\u06cc\u06ba\u06d4",B.Y)
B.ae=t(["\u0628\u06cc\u0686\u0648\u06ba","\u0628\u06cc\u0686\u0646\u06cc","\u0628\u06cc\u0686\u0646\u0627","\u0641\u0631\u0648\u062e\u062a","\u0648\u06cc\u0686\u0646\u06cc","\u0644\u0633\u0679\u0646\u06af","\u0645\u0646\u0688\u06cc"],u.s)
B.H=new A.t("sell_crop","\u0627\u06cc\u067e \u067e\u0631 \u0627\u067e\u0646\u06cc \u0641\u0635\u0644 \u06a9\u06cc\u0633\u06d2 \u0628\u06cc\u0686\u0648\u06ba\u061f",'\u0645\u0646\u0688\u06cc \u0645\u06cc\u06ba \u062c\u0627 \u06a9\u0631 "\u0641\u0631\u0648\u062e\u062a" \u067e\u0631 \u062f\u0628\u0627\u0626\u06cc\u06ba\u060c \u067e\u06be\u0631 "\u0646\u0626\u06cc \u0644\u0633\u0679\u0646\u06af \u0628\u0646\u0627\u0626\u06cc\u06ba"\u06d4 \u0622\u067e \u0641\u0627\u0631\u0645 \u0644\u06a9\u06be \u06a9\u0631 \u0628\u06be\u0631 \u0633\u06a9\u062a\u06d2 \u06c1\u06cc\u06ba \u06cc\u0627 "\u0628\u0648\u0644 \u06a9\u0631 \u0641\u0627\u0631\u0645 \u0628\u06be\u0631\u06cc\u06ba" \u062f\u0628\u0627 \u06a9\u0631 \u0628\u0648\u0644\u06cc\u06ba\u060c \u0645\u062b\u0644\u0627\u064b: \u067e\u0686\u0627\u0633 \u0645\u0646 \u06af\u0646\u062f\u0645\u060c \u06a9\u0645 \u0627\u0632 \u06a9\u0645 \u0642\u06cc\u0645\u062a \u062a\u06cc\u0646 \u06c1\u0632\u0627\u0631 \u0631\u0648\u067e\u06d2 \u0641\u06cc \u0645\u0646\u06d4',B.ae)
B.ak=t(["\u0627\u06cc\u062c\u0646\u0679","\u0632\u0631\u0639\u06cc","\u0633\u0648\u062f\u0627","\u062e\u0648\u062f\u06a9\u0627\u0631","\u0628\u0648\u0644\u06cc"],u.s)
B.N=new A.t("zaraiagent","\u0632\u0631\u0639\u06cc \u0627\u06cc\u062c\u0646\u0679 (ZaraiAgent) \u06a9\u06cc\u0627 \u06a9\u0631\u062a\u0627 \u06c1\u06d2\u061f",'ZaraiAgent \u0622\u067e \u06a9\u06cc \u0637\u0631\u0641 \u0633\u06d2 \u062e\u0631\u06cc\u062f\u0627\u0631\u0648\u06ba \u0633\u06d2 \u0633\u0648\u062f\u0627 \u06a9\u0631\u062a\u0627 \u06c1\u06d2\u06d4 \u0622\u067e \u06a9\u0645 \u0627\u0632 \u06a9\u0645 \u0642\u06cc\u0645\u062a \u0627\u0648\u0631 \u0622\u062e\u0631\u06cc \u062a\u0627\u0631\u06cc\u062e \u0628\u062a\u0627\u062a\u06d2 \u06c1\u06cc\u06ba\u061b \u0627\u0633 \u0633\u06d2 \u06a9\u0645 \u0628\u0648\u0644\u06cc\u0627\u06ba \u062e\u0648\u062f\u0628\u062e\u0648\u062f \u0631\u062f \u06c1\u0648 \u062c\u0627\u062a\u06cc \u06c1\u06cc\u06ba \u0627\u0648\u0631 \u0622\u067e \u06a9\u06cc \u0645\u0627\u0646\u06af\u06cc \u06af\u0626\u06cc \u0642\u06cc\u0645\u062a \u067e\u0631 \u0628\u0648\u0644\u06cc \u062e\u0648\u062f\u0628\u062e\u0648\u062f \u0642\u0628\u0648\u0644 \u06c1\u0648 \u062c\u0627\u062a\u06cc \u06c1\u06d2\u06d4 \u0627\u06af\u0631 \u0622\u067e \u06c1\u0631 \u0628\u0648\u0644\u06cc \u06a9\u0627 \u062c\u0648\u0627\u0628 \u062e\u0648\u062f \u062f\u06cc\u0646\u0627 \u0686\u0627\u06c1\u06cc\u06ba \u062a\u0648 \u0644\u0633\u0679\u0646\u06af \u0628\u0646\u0627\u062a\u06d2 \u0648\u0642\u062a "\u06c1\u0631 \u0628\u0648\u0644\u06cc \u06a9\u0627 \u062c\u0648\u0627\u0628 \u062e\u0648\u062f \u062f\u06cc\u06ba" \u0686\u0646\u06cc\u06ba\u06d4 \u06c1\u0631 \u067e\u06cc\u0634\u06a9\u0634 \u0622\u067e \u0628\u0627\u062a \u0686\u06cc\u062a \u0645\u06cc\u06ba \u0633\u0646 \u0628\u06be\u06cc \u0633\u06a9\u062a\u06d2 \u06c1\u06cc\u06ba\u06d4',B.ak)
B.W=t(["\u0628\u06cc\u0645\u0627\u0631\u06cc","\u067e\u06c1\u0686\u0627\u0646","\u062a\u0635\u0648\u06cc\u0631","\u0627\u0633\u06a9\u06cc\u0646","\u067e\u062a\u06d2"],u.s)
B.J=new A.t("disease_scan","\u0641\u0635\u0644 \u06a9\u06cc \u0628\u06cc\u0645\u0627\u0631\u06cc \u06a9\u06cc\u0633\u06d2 \u067e\u06c1\u0686\u0627\u0646\u0648\u06ba\u061f",'\u0646\u06cc\u0686\u06d2 "\u0628\u06cc\u0645\u0627\u0631\u06cc" \u067e\u0631 \u062c\u0627\u0626\u06cc\u06ba\u060c \u0641\u0635\u0644 \u0645\u0646\u062a\u062e\u0628 \u06a9\u0631\u06cc\u06ba \u0627\u0648\u0631 \u0645\u062a\u0627\u062b\u0631\u06c1 \u067e\u062a\u06d2 \u06a9\u06cc \u0635\u0627\u0641 \u062a\u0635\u0648\u06cc\u0631 \u0644\u06cc\u06ba \u2014 \u062a\u0642\u0631\u06cc\u0628\u0627\u064b \u0627\u06cc\u06a9 \u0628\u0627\u0644\u0634\u062a (15 \u0633\u06cc\u0646\u0679\u06cc \u0645\u06cc\u0679\u0631) \u0641\u0627\u0635\u0644\u06d2 \u0633\u06d2\u060c \u062f\u0646 \u06a9\u06cc \u0627\u0686\u06be\u06cc \u0631\u0648\u0634\u0646\u06cc \u0645\u06cc\u06ba\u06d4 \u0637\u0631\u06cc\u0642\u06c1 \u062c\u0627\u0646\u0646\u06d2 \u06a9\u06d2 \u0644\u06cc\u06d2 "\u0627\u0686\u06be\u06cc \u062a\u0635\u0648\u06cc\u0631 \u0644\u06cc\u0646\u06d2 \u06a9\u06cc \u06c1\u062f\u0627\u06cc\u0627\u062a \u062f\u06cc\u06a9\u06be\u06cc\u06ba" \u062f\u0628\u0627\u0626\u06cc\u06ba\u06d4 \u062c\u0627\u0646\u0686 \u0641\u0648\u0646 \u067e\u0631 \u06c1\u06cc \u06c1\u0648\u062a\u06cc \u06c1\u06d2\u060c \u0627\u0646\u0679\u0631\u0646\u06cc\u0679 \u06a9\u06cc \u0636\u0631\u0648\u0631\u062a \u0646\u06c1\u06cc\u06ba\u06d4',B.W)
B.a5=t([B.I,B.Q,B.O,B.K,B.R,B.P,B.L,B.M,B.H,B.N,B.J],A.as("m<t>"))
B.l=new A.f(0,"home")
B.m=new A.f(1,"soil")
B.v=new A.f(2,"disease")
B.A=new A.f(3,"aiHelp")
B.B=new A.f(4,"profile")
B.D=new A.f(8,"reels")
B.C=new A.f(6,"crop")
B.i=new A.f(7,"insights")
B.E=new A.f(9,"cropHub")
B.e=new A.f(10,"planting")
B.f=new A.f(11,"addCrop")
B.n=new A.f(12,"negotiations")
B.o=new A.f(13,"orders")
B.aL=new A.f(14,"bids")
B.p=new A.f(15,"reelsSearch")
B.q=new A.f(16,"uploadReel")
B.r=new A.f(17,"back")
B.t=new A.f(18,"logout")
B.u=new A.f(19,"guide")
B.w=new A.f(20,"newListing")
B.x=new A.f(21,"myReels")
B.y=new A.f(22,"savedReels")
B.z=new A.f(23,"language")
B.a8=t(["\u06c1\u0648\u0645","\u06c1\u0648\u0645 \u067e\u06cc\u062c","\u06af\u06be\u0631","\u06c1\u0645 \u067e\u0631 \u062c\u0627\u0624","\u06c1\u0645 \u067e\u0631 \u0686\u0644\u0648","\u06c1\u0645 \u062a\u06d2 \u062c\u0627\u0624","\u06c1\u0645 \u062a\u06d2 \u0686\u0644\u0648","home","ghar","\u0645\u06cc\u0646 \u067e\u06cc\u062c","\u067e\u06c1\u0644\u0627 \u0635\u0641\u062d\u06c1","main page"],u.s)
B.ad=t(["\u0645\u0679\u06cc","\u0645\u06cc\u0679\u06cc","\u0632\u0645\u06cc\u0646","\u062a\u062c\u0632\u06cc\u06c1","soil","mitti","zameen","soil test"],u.s)
B.V=t(["\u0628\u06cc\u0645\u0627\u0631\u06cc","\u0628\u06cc\u0645\u0627\u0631\u06cc\u0627\u06ba","\u067e\u062a\u0648\u06ba","\u067e\u062a\u06d2","\u067e\u062a\u06cc\u0627\u06ba","\u06a9\u0646\u06af\u06cc","\u0632\u0646\u06af","\u062f\u06be\u0628\u06d2","\u062f\u0627\u063a","\u0633\u0646\u0688\u06cc","disease","bimari","sick","pest","pests","insect","fungus","spots","health","bemari","keera","\u06a9\u06cc\u0691\u0627 \u0644\u06af","\u06a9\u06cc\u0691\u06d2 \u0644\u06af","\u0633\u0648\u0646\u0688\u06cc","\u0631\u0648\u06af","\u0633\u06a9\u06cc\u0646","\u067e\u062a\u06c1 \u0633\u06a9\u06cc\u0646","scan","scan leaf"],u.s)
B.aj=t(["\u0645\u062f\u062f","\u0633\u0648\u0627\u0644","\u0627\u06d2 \u0622\u0626\u06cc","help","madad","sawal","question","assistant","\u0632\u0631\u0639\u06cc \u062f\u0648\u0633\u062a","\u0632\u0631\u0639\u06cc \u0688\u0627\u06a9\u0679\u0631","\u0645\u0627\u06c1\u0631","\u067e\u0648\u0686\u06be\u0646\u0627","zarai dost","chatbot"],u.s)
B.am=t(["\u067e\u0631\u0648\u0641\u0627\u0626\u0644","\u067e\u0631\u0648\u0641\u06cc\u0644","\u0627\u06a9\u0627\u0624\u0646\u0679","profile","account","settings","\u0645\u06cc\u0631\u06cc \u0645\u0639\u0644\u0648\u0645\u0627\u062a","\u0633\u06cc\u0679\u0646\u06af","\u0633\u06cc\u0679\u0646\u06af\u0632","\u062a\u0631\u062a\u06cc\u0628\u0627\u062a"],u.s)
B.a6=t(["\u0631\u06cc\u0644\u0632","\u0648\u06cc\u0688\u06cc\u0648","\u0648\u06cc\u0688\u06cc\u0648\u0632","\u0648\u0688\u06cc\u0648","reels","reel","video","\u0648\u06cc\u0688\u06cc\u0648\u0627\u06ba","videos"],u.s)
B.aa=t(["\u0645\u0646\u0688\u06cc","\u0628\u0627\u0632\u0627\u0631","\u0645\u0627\u0631\u06a9\u06cc\u0679","\u0628\u06cc\u0686\u0646\u0627","\u0628\u06cc\u0686\u0646\u06cc","\u0628\u06cc\u0686\u0646\u06d2","\u0648\u06cc\u0686\u0646\u0627","\u0648\u06cc\u0686\u0646\u06cc","\u0641\u0631\u0648\u062e\u062a","\u062e\u0631\u06cc\u062f\u0627\u0631","market","mandi","bazar","sell","selling","buyer","buyers","bechna","bechni","bechne","\u0645\u0627\u0644 \u0628\u06cc\u0686\u0646\u0627","\u0648\u06cc\u0686\u0768\u0627","\u062e\u0631\u06cc\u062f\u0627\u0631\u06cc","veechna"],u.s)
B.a_=t(["\u0641\u0635\u0644","\u0641\u0635\u0644\u06cc\u06ba","\u0644\u0633\u0679\u0646\u06af","crop","fasal","listing","listings"],u.s)
B.a2=t(["\u0631\u06cc\u0679","\u0642\u06cc\u0645\u062a","\u0628\u06be\u0627\u0624","\u0628\u06be\u0627\u0648","\u0628\u06be\u0627\u0621","\u0645\u0646\u0688\u06cc \u06a9\u06d2 \u0631\u06cc\u0679","\u0645\u0646\u0688\u06cc \u06a9\u0627 \u0631\u06cc\u0679","\u0645\u0646\u0688\u06cc \u06a9\u06d2 \u0628\u06be\u0627\u0624","rate","price","prices","bhao","bhav","market rate","market price","mandi rate","\u0646\u0631\u062e","\u0631\u06cc\u0679\u0633","\u06a9\u062a\u0646\u06d2 \u06a9\u0627 \u0628\u06a9","rates","mandi bhao"],u.s)
B.an=t(["\u0645\u0634\u0648\u0631\u06c1","\u0645\u0634\u0648\u0631\u06d2","\u062f\u06cc\u06a9\u06be \u0628\u06be\u0627\u0644","\u0641\u0635\u0644 \u06a9\u0627 \u0645\u0634\u0648\u0631\u06c1","\u0641\u0635\u0644 \u06a9\u06cc \u062f\u06cc\u06a9\u06be \u0628\u06be\u0627\u0644","\u0632\u0631\u0639\u06cc \u0645\u0634\u0648\u0631\u06c1","advisory","crop advisory","crop hub","mashwara","\u0641\u0635\u0644 \u06a9\u0627 \u062d\u0627\u0644","\u0641\u0635\u0644 \u06a9\u06cc \u062d\u0627\u0644\u062a","\u0641\u0635\u0644 \u062f\u0627 \u062d\u0627\u0644","\u0627\u0644\u0631\u0679","crop status"],u.s)
B.a4=t(["\u0628\u0648\u0627\u0626\u06cc \u06a9\u0627 \u0645\u0646\u0635\u0648\u0628\u06c1","\u0628\u06cc\u062c\u0627\u0626\u06cc \u06a9\u0627 \u0645\u0646\u0635\u0648\u0628\u06c1","\u06a9\u0627\u0634\u062a \u06a9\u0627 \u0645\u0646\u0635\u0648\u0628\u06c1","\u0628\u0648\u0627\u0626\u06cc \u062f\u0627 \u0645\u0646\u0635\u0648\u0628\u06c1","\u0628\u06cc\u062c\u0627\u0626\u06cc \u062f\u0627 \u0645\u0646\u0635\u0648\u0628\u06c1","planting plan","sowing plan"],u.s)
B.a3=t(["\u0646\u0626\u06cc \u0641\u0635\u0644","\u0641\u0635\u0644 \u0634\u0627\u0645\u0644","\u0641\u0635\u0644 \u0644\u06af\u0627\u0626\u06cc","\u0641\u0635\u0644 \u062f\u0631\u062c","\u0646\u0648\u06cc\u06ba \u0641\u0635\u0644","add crop","new crop"],u.s)
B.af=t(["\u0628\u0627\u062a \u0686\u06cc\u062a","\u0645\u0630\u0627\u06a9\u0631\u0627\u062a","\u0633\u0648\u062f\u06d2 \u0628\u0627\u0632\u06cc","negotiation","negotiations","baat cheet","\u06af\u0644 \u0628\u0627\u062a","\u0686\u06cc\u0679"],u.s)
B.as=t(["\u0622\u0631\u0688\u0631","\u0622\u0631\u0688\u0631\u0632","\u0622\u0688\u0631","order","orders","\u0645\u06cc\u0631\u06d2 \u0633\u0648\u062f\u06d2","\u0688\u06cc\u0644","deal","deals"],u.s)
B.Z=t(["\u0628\u0648\u0644\u06cc\u0627\u06ba","\u0645\u06cc\u0631\u06cc \u0628\u0648\u0644\u06cc","bids","my bids","boli","\u0645\u06cc\u0631\u06cc\u0627\u06ba \u0628\u0648\u0644\u06cc\u0627\u06ba","\u0628\u0688\u0632"],u.s)
B.al=t(["\u062a\u0644\u0627\u0634","\u0648\u06cc\u0688\u06cc\u0648 \u062a\u0644\u0627\u0634","\u0631\u06cc\u0644\u0632 \u062a\u0644\u0627\u0634","\u0648\u06cc\u0688\u06cc\u0648 \u0688\u06be\u0648\u0646\u0688\u0648","\u0648\u06cc\u0688\u06cc\u0648 \u0644\u0628\u06be\u0648","\u0631\u06cc\u0644\u0632 \u0645\u06cc\u06ba \u062a\u0644\u0627\u0634","search video","explore"],u.s)
B.ab=t(["\u0627\u067e\u0644\u0648\u0688","\u0627\u067e \u0644\u0648\u0688","\u0648\u06cc\u0688\u06cc\u0648 \u0627\u067e\u0644\u0648\u0688","\u0648\u06cc\u0688\u06cc\u0648 \u0628\u0646\u0627\u0624","upload","upload video","\u0648\u06cc\u0688\u06cc\u0648 \u0688\u0627\u0644\u0648","\u0648\u06cc\u0688\u06cc\u0648 \u0644\u06af\u0627\u0624","\u0648\u06cc\u0688\u06cc\u0648 \u067e\u0627\u0624","\u0648\u06cc\u0688\u06cc\u0648 \u0631\u06cc\u06a9\u0627\u0631\u0688"],u.s)
B.ah=t(["\u0648\u0627\u067e\u0633","\u067e\u06cc\u0686\u06be\u06d2 \u062c\u0627\u0624","\u067e\u0686\u06be\u06d2","back","go back","wapas","\u067e\u06cc\u0686\u06be\u06d2","\u067e\u0686\u06be\u0644\u0627 \u0635\u0641\u062d\u06c1","\u0628\u0646\u062f \u06a9\u0631\u0648","\u0628\u0646\u062f \u06a9\u0631\u06cc\u06ba","close"],u.s)
B.ap=t(["\u0644\u0627\u06af \u0622\u0624\u0679","\u0644\u0627\u06af \u0627\u0624\u0679","logout","log out","sign out","\u0628\u0627\u06c1\u0631 \u0646\u06a9\u0644\u0648","\u0633\u0627\u0626\u0646 \u0622\u0624\u0679"],u.s)
B.ai=t(["\u0631\u06c1\u0646\u0645\u0627\u0626\u06cc","\u0645\u06cc\u06ba \u06a9\u06c1\u0627\u06ba \u06c1\u0648\u06ba","\u06cc\u06c1\u0627\u06ba \u06a9\u06cc\u0627 \u06c1\u06d2","\u06a9\u06cc\u0627 \u0628\u0648\u0644\u0648\u06ba","\u06a9\u06cc\u0627 \u06a9\u06c1\u0648\u06ba","\u0645\u06cc\u06ba \u06a9\u062a\u06be\u06d2 \u0622\u06ba","\u0627\u06cc\u062a\u06be\u06d2 \u06a9\u06cc \u0627\u06d2","guide","where am i","what can i say","kahan hoon","\u06a9\u0648\u0646 \u0633\u0627 \u0635\u0641\u062d\u06c1","\u06a9\u06cc\u06c1\u0691\u0627 \u0635\u0641\u062d\u06c1","\u06c1\u062f\u0627\u06cc\u0627\u062a","\u06cc\u06c1 \u06a9\u06cc\u0627 \u06c1\u06d2","what is here"],u.s)
B.ao=t(["\u0646\u0626\u06cc \u0644\u0633\u0679\u0646\u06af","\u0644\u0633\u0679\u0646\u06af \u0628\u0646\u0627\u0624","\u0644\u0633\u0679\u0646\u06af \u0644\u06af\u0627\u0624","\u0644\u0633\u0679\u0646\u06af \u0688\u0627\u0644\u0648","\u0646\u0648\u06cc\u06ba \u0644\u0633\u0679\u0646\u06af","\u0627\u0634\u062a\u06c1\u0627\u0631","new listing","post listing","add listing"],u.s)
B.ac=t(["\u0645\u06cc\u0631\u06cc \u0648\u06cc\u0688\u06cc\u0648\u0632","\u0645\u06cc\u0631\u06cc \u0648\u06cc\u0688\u06cc\u0648","\u0645\u06cc\u0631\u06cc \u0631\u06cc\u0644\u0632","\u0627\u067e\u0646\u06cc \u0648\u06cc\u0688\u06cc\u0648\u0632","\u0645\u06cc\u0631\u06cc\u0627\u06ba \u0648\u06cc\u0688\u06cc\u0648\u0627\u06ba","my videos","my reels"],u.s)
B.at=t(["\u0645\u062d\u0641\u0648\u0638","\u0645\u062d\u0641\u0648\u0638 \u0648\u06cc\u0688\u06cc\u0648","\u0645\u062d\u0641\u0648\u0638 \u06a9\u06cc\u062a\u06cc","\u0633\u06cc\u0648 \u06a9\u06cc","\u0633\u06cc\u0648 \u0648\u0627\u0644\u06cc","saved videos","saved reels","saved"],u.s)
B.a7=t(["\u0632\u0628\u0627\u0646","\u0632\u0628\u0627\u0646 \u0628\u062f\u0644","\u0628\u0648\u0644\u06cc \u0628\u062f\u0644","\u0627\u0646\u06af\u0631\u06cc\u0632\u06cc","\u0627\u0646\u06af\u0644\u0634","\u0627\u0631\u062f\u0648 \u0645\u06cc\u06ba","language","english","urdu"],u.s)
B.au=new A.ay([B.l,B.a8,B.m,B.ad,B.v,B.V,B.A,B.aj,B.B,B.am,B.D,B.a6,B.h,B.aa,B.C,B.a_,B.i,B.a2,B.E,B.an,B.e,B.a4,B.f,B.a3,B.n,B.af,B.o,B.as,B.aL,B.Z,B.p,B.al,B.q,B.ab,B.r,B.ah,B.t,B.ap,B.u,B.ai,B.w,B.ao,B.x,B.ac,B.y,B.at,B.z,B.a7],A.as("ay<f,N<c>>"))
B.aC={"\u0633\u0648":0,"\u06c1\u0632\u0627\u0631":1,"\u0644\u0627\u06a9\u06be":2,"\u06a9\u0631\u0648\u0691":3}
B.av=new A.C(B.aC,[100,1000,1e5,1e7],u.J)
B.aF={"\u0645\u0646":0,"\u06a9\u0644\u0648":1,"\u06a9\u0644\u0648\u06af\u0631\u0627\u0645":2,"\u0679\u0646":3}
B.aw=new A.C(B.aF,[40,1,1,1000],u.J)
B.aB={"\u0637":0,"\u0679":1,"\u0635":2,"\u062b":3,"\u0630":4,"\u0636":5,"\u0638":6,"\u0688":7,"\u0691":8,"\u062d":9,"\u0647":10,"\u06ba":11,"\u0649":12,"\u0623":13,"\u0625":14,"\u0622":15}
B.ax=new A.C(B.aB,["\u062a","\u062a","\u0633","\u0633","\u0632","\u0632","\u0632","\u062f","\u0631","\u06c1","\u06c1","\u0646","\u06cc","\u0627","\u0627","\u0627"],u.w)
B.aE={wheat:0,maize:1,rice:2,cotton:3,potato:4,tomato:5,onion:6,sugarcane:7}
B.ay=new A.C(B.aE,["\u06af\u0646\u062f\u0645","\u0645\u06a9\u0626\u06cc","\u0686\u0627\u0648\u0644","\u06a9\u067e\u0627\u0633","\u0622\u0644\u0648","\u0679\u0645\u0627\u0679\u0631","\u067e\u06cc\u0627\u0632","\u06af\u0646\u0627"],u.w)
B.aH={"\u0635\u0641\u0631":0,"\u0627\u06cc\u06a9":1,"\u0627\u06a9":2,"\u062f\u0648":3,"\u062a\u06cc\u0646":4,"\u062a\u0646":5,"\u0686\u0627\u0631":6,"\u067e\u0627\u0646\u0686":7,"\u067e\u0646\u062c":8,"\u0686\u06be":9,"\u0686\u06be\u06d2":10,"\u0633\u0627\u062a":11,"\u0633\u062a":12,"\u0622\u0679\u06be":13,"\u0627\u0679\u06be":14,"\u0646\u0648":15,"\u062f\u0633":16,"\u06af\u06cc\u0627\u0631\u06c1":17,"\u06af\u06cc\u0627\u0631\u0627\u06ba":18,"\u0628\u0627\u0631\u06c1":19,"\u0628\u0627\u0631\u06c1\u0627\u06ba":20,"\u062a\u06cc\u0631\u06c1":21,"\u062a\u06cc\u0631\u0627\u06ba":22,"\u0686\u0648\u062f\u06c1":23,"\u0686\u0648\u062f\u0627\u06ba":24,"\u067e\u0646\u062f\u0631\u06c1":25,"\u067e\u0646\u062f\u0631\u0627\u06ba":26,"\u0633\u0648\u0644\u06c1":27,"\u0633\u0648\u0644\u0627\u06ba":28,"\u0633\u062a\u0631\u06c1":29,"\u0633\u062a\u0627\u0631\u0627\u06ba":30,"\u0627\u0679\u06be\u0627\u0631\u06c1":31,"\u0627\u0679\u06be\u0627\u0631\u0627\u06ba":32,"\u0627\u0646\u06cc\u0633":33,"\u0627\u0646\u06cc\u06c1\u06c1":34,"\u0628\u06cc\u0633":35,"\u0648\u06cc\u06c1\u06c1":36,"\u0648\u06cc\u06c1":37,"\u0627\u06a9\u06cc\u0633":38,"\u0627\u06a9\u06cc\u06c1\u06c1":39,"\u0628\u0627\u0626\u06cc\u0633":40,"\u0628\u0627\u0626\u06cc":41,"\u062a\u0626\u06cc\u0633":42,"\u062a\u06cc\u0626\u0633":43,"\u062a\u06cc\u0626\u06cc":44,"\u0686\u0648\u0628\u06cc\u0633":45,"\u0686\u0648\u0628\u06cc":46,"\u067e\u0686\u06cc\u0633":47,"\u067e\u0686\u06cc\u06c1":48,"\u067e\u0686\u06cc\u06c1\u0627\u06ba":49,"\u0686\u06be\u0628\u06cc\u0633":50,"\u0686\u06be\u0628\u06cc":51,"\u0633\u062a\u0627\u0626\u06cc\u0633":52,"\u0633\u062a\u0627\u0626\u06cc":53,"\u0627\u0679\u06be\u0627\u0626\u06cc\u0633":54,"\u0627\u0679\u06be\u0627\u0626\u06cc":55,"\u0627\u0646\u062a\u06cc\u0633":56,"\u0627\u0646\u062a\u06cc":57,"\u062a\u06cc\u0633":58,"\u062a\u06cc\u06c1\u06c1":59,"\u0627\u06a9\u062a\u06cc\u0633":60,"\u0628\u062a\u06cc\u0633":61,"\u062a\u06cc\u0646\u062a\u06cc\u0633":62,"\u0686\u0648\u0646\u062a\u06cc\u0633":63,"\u067e\u06cc\u0646\u062a\u06cc\u0633":64,"\u0686\u06be\u062a\u06cc\u0633":65,"\u0633\u06cc\u0646\u062a\u06cc\u0633":66,"\u0627\u0691\u062a\u06cc\u0633":67,"\u0627\u0646\u062a\u0627\u0644\u06cc\u0633":68,"\u0686\u0627\u0644\u06cc\u0633":69,"\u0686\u0627\u0644\u06cc":70,"\u0627\u06a9\u062a\u0627\u0644\u06cc\u0633":71,"\u0628\u06cc\u0627\u0644\u06cc\u0633":72,"\u062a\u06cc\u0646\u062a\u0627\u0644\u06cc\u0633":73,"\u0686\u0648\u0627\u0644\u06cc\u0633":74,"\u067e\u06cc\u0646\u062a\u0627\u0644\u06cc\u0633":75,"\u0686\u06be\u06cc\u0627\u0644\u06cc\u0633":76,"\u0633\u06cc\u0646\u062a\u0627\u0644\u06cc\u0633":77,"\u0627\u0691\u062a\u0627\u0644\u06cc\u0633":78,"\u0627\u0646\u0686\u0627\u0633":79,"\u067e\u0686\u0627\u0633":80,"\u067e\u0646\u062c\u0627\u06c1":81,"\u0627\u06a9\u0627\u0648\u0646":82,"\u0628\u0627\u0648\u0646":83,"\u062a\u0631\u067e\u0646":84,"\u0686\u0648\u0646":85,"\u0686\u0648\u0651\u0646":86,"\u067e\u0686\u067e\u0646":87,"\u0686\u06be\u067e\u0646":88,"\u0633\u062a\u0627\u0648\u0646":89,"\u0627\u0679\u06be\u0627\u0648\u0646":90,"\u0627\u0646\u0633\u0679\u06be":91,"\u0633\u0627\u0679\u06be":92,"\u0633\u0679\u06be":93,"\u0627\u06a9\u0633\u0679\u06be":94,"\u0628\u0627\u0633\u0679\u06be":95,"\u062a\u0631\u06cc\u0633\u0679\u06be":96,"\u0686\u0648\u0646\u0633\u0679\u06be":97,"\u067e\u06cc\u0646\u0633\u0679\u06be":98,"\u0686\u06be\u06cc\u0627\u0633\u0679\u06be":99,"\u0633\u0691\u0633\u0679\u06be":100,"\u0627\u0691\u0633\u0679\u06be":101,"\u0627\u0646\u06c1\u062a\u0631":102,"\u0633\u062a\u0631":103,"\u0627\u06a9\u06c1\u062a\u0631":104,"\u0628\u06c1\u062a\u0631":105,"\u062a\u06c1\u062a\u0631":106,"\u0686\u0648\u06c1\u062a\u0631":107,"\u067e\u0686\u06be\u062a\u0631":108,"\u0686\u06be\u06c1\u062a\u0631":109,"\u0633\u062a\u062a\u0631":110,"\u0627\u0679\u06be\u06c1\u062a\u0631":111,"\u0627\u0646\u0627\u0633\u06cc":112,"\u0627\u0633\u06cc":113,"\u0627\u06a9\u06cc\u0627\u0633\u06cc":114,"\u0628\u06cc\u0627\u0633\u06cc":115,"\u062a\u0631\u0627\u0633\u06cc":116,"\u0686\u0648\u0631\u0627\u0633\u06cc":117,"\u067e\u0686\u0627\u0633\u06cc":118,"\u0686\u06be\u06cc\u0627\u0633\u06cc":119,"\u0633\u062a\u0627\u0633\u06cc":120,"\u0627\u0679\u06be\u0627\u0633\u06cc":121,"\u0646\u0648\u0627\u0633\u06cc":122,"\u0646\u0648\u06d2":123,"\u0627\u06a9\u0627\u0646\u0648\u06d2":124,"\u0628\u0627\u0646\u0648\u06d2":125,"\u062a\u0631\u0627\u0646\u0648\u06d2":126,"\u0686\u0648\u0631\u0627\u0646\u0648\u06d2":127,"\u067e\u0686\u0627\u0646\u0648\u06d2":128,"\u0686\u06be\u06cc\u0627\u0646\u0648\u06d2":129,"\u0633\u062a\u0627\u0646\u0648\u06d2":130,"\u0627\u0679\u06be\u0627\u0646\u0648\u06d2":131,"\u0646\u0646\u0627\u0646\u0648\u06d2":132,"\u0688\u06cc\u0691\u06be":133,"\u0688\u06be\u0627\u0626\u06cc":134,"\u0627\u0691\u06be\u0627\u0626\u06cc":135,"\u0633\u0648\u0627":136}
B.az=new A.C(B.aH,[0,1,1,2,3,3,4,5,5,6,6,7,7,8,8,9,10,11,11,12,12,13,13,14,14,15,15,16,16,17,17,18,18,19,19,20,20,20,21,21,22,22,23,23,23,24,24,25,25,25,26,26,27,27,28,28,29,29,30,30,31,32,33,34,35,36,37,38,39,40,40,41,42,43,44,45,46,47,48,49,50,50,51,52,53,54,54,55,56,57,58,59,60,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,1.5,2.5,2.5,1.25],u.J)
B.aG={"\u06af\u0646\u062f\u0645":0,"\u06a9\u0646\u06a9":1,"\u0645\u06a9\u0626\u06cc":2,"\u0686\u0627\u0648\u0644":3,"\u062f\u06be\u0627\u0646":4,"\u06a9\u067e\u0627\u0633":5,"\u06a9\u067e\u0627\u06c1":6,"\u0622\u0644\u0648":7,"\u0622\u0644\u0648\u0627\u06ba":8,"\u0686\u0648\u0644":9,"\u0679\u0645\u0627\u0679\u0631":10,"\u067e\u06cc\u0627\u0632":11,"\u06af\u0646\u0627":12,wheat:13,gandam:14,gandum:15,gandham:16,kanak:17,maize:18,corn:19,makai:20,rice:21,chawal:22,cotton:23,kapas:24,potato:25,potatoes:26,aloo:27,tomato:28,tomatoes:29,onion:30,onions:31,sugarcane:32}
B.aA=new A.C(B.aG,["wheat","wheat","maize","rice","rice","cotton","cotton","potato","potato","rice","tomato","onion","sugarcane","wheat","wheat","wheat","wheat","wheat","maize","maize","maize","rice","rice","cotton","cotton","potato","potato","potato","tomato","tomato","onion","onion","sugarcane"],u.w)
B.aI=new A.br(0,"accept")
B.aJ=new A.br(1,"reject")
B.k=new A.az([B.l,B.m,B.v,B.A,B.B,B.h,B.C,B.i,B.D,B.E,B.e,B.f,B.n,B.o,B.p,B.q,B.r,B.t,B.u,B.w,B.x,B.y,B.z],A.as("az<f>"))
B.aD={"\u0631\u0648\u067e\u06d2":0,"\u0631\u0648\u067e\u0626\u06d2":1,"\u0631\u0648\u067e\u06cc\u06c1":2,"\u0631\u0648\u067e\u06cc\u06d2":3,"\u0631\u0648\u067e\u06cc":4,rs:5,rupees:6}
B.aK=new A.av(B.aD,7,A.as("av<c>"))})();(function staticFields(){$.y=A.n([],A.as("m<h>"))
$.da=null
$.cZ=null
$.cY=null})();(function lazyInitializers(){var t=hunkHelpers.lazyFinal
t($,"fV","dQ",()=>A.dI("_$dart_dartClosure"))
t($,"fU","cO",()=>A.dI("_$dart_dartClosure_dartJSInterop"))
t($,"ho","e5",()=>A.n([new J.bl()],A.as("m<aR>")))
t($,"fX","dR",()=>A.R(A.bZ({
toString:function(){return"$receiver$"}})))
t($,"fY","dS",()=>A.R(A.bZ({$method$:null,
toString:function(){return"$receiver$"}})))
t($,"fZ","dT",()=>A.R(A.bZ(null)))
t($,"h_","dU",()=>A.R(function(){var $argumentsExpr$="$arguments$"
try{null.$method$($argumentsExpr$)}catch(s){return s.message}}()))
t($,"h2","dX",()=>A.R(A.bZ(void 0)))
t($,"h3","dY",()=>A.R(function(){var $argumentsExpr$="$arguments$"
try{(void 0).$method$($argumentsExpr$)}catch(s){return s.message}}()))
t($,"h1","dW",()=>A.R(A.de(null)))
t($,"h0","dV",()=>A.R(function(){try{null.$method$}catch(s){return s.message}}()))
t($,"h5","e_",()=>A.R(A.de(void 0)))
t($,"h4","dZ",()=>A.R(function(){try{(void 0).$method$}catch(s){return s.message}}()))
t($,"hi","e2",()=>{var s=u.N
return A.w(["\u0645\u06cc\u0631\u06cc","\u0645\u06cc\u0631\u06d2","\u0642\u0633\u0645\u062a","\u067e\u06cc\u0686\u06be\u06d2","\u0628\u06cc\u0686\u06be\u06d2","\u0628\u06cc\u0686\u06d2","\u0628\u06cc\u062c\u0646\u0627","\u0628\u06cc\u062c\u0646\u06cc","\u0628\u06cc\u062c\u0646\u06d2","\u0628\u06cc\u062c\u0648","\u06a9\u0646\u06cc","some","come","tell","well","self","best","rest","late","date","rice","drop"],s).v(0,A.v(),s).A(0)})
t($,"hn","e4",()=>{var s=u.N
return A.w(["\u0645\u0633\u062a\u0631\u062f","\u0631\u062f","\u0646\u06c1\u06cc\u06ba","\u0646\u0626\u06cc\u06ba","\u0646\u06c1","\u0627\u0646\u06a9\u0627\u0631"],s).v(0,A.v(),s).A(0)})
t($,"h6","e0",()=>{var s=u.N
return A.w(["\u0642\u0628\u0648\u0644","\u0645\u0646\u0638\u0648\u0631","\u0645\u0646\u0648","\u0679\u06be\u06cc\u06a9","\u06c1\u0627\u06ba","\u062c\u06cc"],s).v(0,A.v(),s).A(0)})
t($,"hk","ae",()=>{var s,r,q=A.a2(u.N,u.i)
for(s=B.az.gF().gl(0);s.j();){r=s.gk()
q.u(0,A.z(r.a),r.b)}return q})
t($,"hp","af",()=>{var s,r,q=A.a2(u.N,u.i)
for(s=B.av.gF().gl(0);s.j();){r=s.gk()
q.u(0,A.z(r.a),r.b)}return q})
t($,"hq","ba",()=>{var s,r,q=A.a2(u.N,u.i)
for(s=B.aw.gF().gl(0);s.j();){r=s.gk()
q.u(0,A.z(r.a),r.b)}return q})
t($,"hh","cr",()=>B.aK.v(0,A.v(),u.N).A(0))
t($,"h7","cP",()=>{var s,r,q=u.N
q=A.a2(q,q)
for(s=B.aA.gF().gl(0);s.j();){r=s.gk()
q.u(0,A.z(r.a),r.b)}return q})
t($,"ha","e1",()=>A.z("\u0633\u0627\u0691\u06be\u06d2"))
t($,"hf","cS",()=>{var s=u.N
return A.w(["\u06a9\u0645","\u06af\u06be\u0679","\u06af\u06c1\u0679","\u0631\u06cc\u0632\u0631\u0648"],s).v(0,A.v(),s).A(0)})
t($,"hd","cp",()=>{var s=u.N
return A.w(["\u062a\u0631\u062c\u06cc\u062d\u06cc","\u067e\u0633\u0646\u062f\u06cc\u062f\u06c1","\u0679\u0627\u0631\u06af\u0679","\u06c1\u062f\u0641"],s).v(0,A.v(),s).A(0)})
t($,"hb","co",()=>{var s=u.N
return A.w(["\u06a9\u0627\u0624\u0646\u0679\u0631","\u062c\u0648\u0627\u0628\u06cc"],s).v(0,A.v(),s).A(0)})
t($,"hg","cT",()=>{var s=u.N
return A.w(["\u0633\u06a9\u0648\u0631","\u0627\u0633\u06a9\u0648\u0631","\u0631\u06cc\u0679\u0646\u06af"],s).v(0,A.v(),s).A(0)})
t($,"hc","cR",()=>{var s=u.N
return A.w(["\u06a9\u0645","\u06af\u06be\u0679","\u06af\u06c1\u0679"],s).v(0,A.v(),s).A(0)})
t($,"he","cq",()=>{var s=u.N
return A.w(["\u0642\u06cc\u0645\u062a","\u0631\u06cc\u0679","\u0628\u06be\u0627\u0624","\u0628\u06be\u0627\u0648","\u0628\u06be\u0627\u0621","\u06a9\u0627\u0624\u0646\u0679\u0631","\u062a\u0631\u062c\u06cc\u062d\u06cc"],s).v(0,A.v(),s).A(0)})
t($,"h8","cn",()=>{var s=u.N
return A.w(["\u062f\u0646","\u062f\u0646\u06d2","\u062f\u0646\u0627\u06ba","\u062f\u0646\u0648\u06ba"],s).v(0,A.v(),s).A(0)})
t($,"hs","cs",()=>{var s=u.N
return A.w(["\u06c1\u0641\u062a\u06c1","\u06c1\u0641\u062a\u06d2","\u06c1\u0641\u062a\u0648\u06ba"],s).v(0,A.v(),s).A(0)})
t($,"hm","b9",()=>{var s=u.N
return A.w(["\u0641\u06cc","\u06c1\u0631"],s).v(0,A.v(),s).A(0)})
t($,"hr","e6",()=>{var s,r=u.N,q=A.a2(r,r)
for(r=A.a3(["\u0645\u0646","maund","\u06a9\u0644\u0648","kg","\u06a9\u0644\u0648\u06af\u0631\u0627\u0645","kg","\u0679\u0646","ton"],r,r).gF().gl(0);r.j();){s=r.gk()
q.u(0,A.z(s.a),s.b)}return q})
t($,"hl","cU",()=>{var s,r,q=u.N,p=A.a2(q,u.K)
for(s=$.cP().gF().gl(0);s.j();){r=s.gk()
p.u(0,r.a,"crop:"+r.b)}for(s=$.co().gl(0);s.j();)p.u(0,s.gk(),"counter")
for(s=$.cp().gl(0);s.j();)p.u(0,s.gk(),"preferred")
for(s=$.cT().gl(0);s.j();)p.u(0,s.gk(),"score")
for(q=A.cy($.cq(),q),s=A.cy($.co(),u.X),s.ai(0,$.cp()),s=q.aG(s).gl(0);s.j();)p.u(0,s.gk(),"price")
for(q=$.cr().gl(0);q.j();)p.u(0,q.gk(),"money")
return p})
t($,"h9","cQ",()=>{var s=u.N
return A.w(["\u0633\u06d2","\u062a\u0648\u06ba"],s).v(0,A.v(),s).A(0)})
t($,"hj","e3",()=>{var s=u.N
return A.w(["\u0646\u06c1\u06cc\u06ba","\u0646\u0626\u06cc\u06ba","\u0646\u06c1"],s).v(0,A.v(),s).A(0)})})();(function nativeSupport(){!function(){var t=function(a){var n={}
n[a]=1
return Object.keys(hunkHelpers.convertToFastObject(n))[0]}
v.getIsolateTag=function(a){return t("___dart_"+a+v.isolateTag)}
var s="___dart_isolate_tags_"
var r=Object[s]||(Object[s]=Object.create(null))
var q="_ZxYxX"
for(var p=0;;p++){var o=t(q+"_"+p+"_")
if(!(o in r)){r[o]=1
v.isolateTag=o
break}}}()
hunkHelpers.setOrUpdateInterceptorsByTag({})
hunkHelpers.setOrUpdateLeafTags({})})()
Function.prototype.$0=function(){return this()}
Function.prototype.$3=function(a,b,c){return this(a,b,c)}
Function.prototype.$2=function(a,b){return this(a,b)}
Function.prototype.$1=function(a){return this(a)}
convertAllToFastObject(w)
convertToFastObject($);(function(a){if(typeof document==="undefined"){a(null)
return}if(typeof document.currentScript!="undefined"){a(document.currentScript)
return}var t=document.scripts
function onLoad(b){for(var r=0;r<t.length;++r){t[r].removeEventListener("load",onLoad,false)}a(b.target)}for(var s=0;s<t.length;++s){t[s].addEventListener("load",onLoad,false)}})(function(a){v.currentScript=a
var t=A.fI
if(typeof dartMainRunner==="function"){dartMainRunner(t,[])}else{t([])}})})()
//# sourceMappingURL=understand.js.map
