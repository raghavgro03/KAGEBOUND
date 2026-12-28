import * as T from "three";
import { Reflector } from "three/addons/objects/Reflector.js";

const noise = `
float hash(vec2 p){return fract(sin(dot(mod(p,321.),vec2(41.3,289.1)))*4571.3);}
float noise(vec2 p){
 vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
`;
const output = `
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`;

export function atmosphere(scene, time) {
  const sky = new T.Mesh(
    new T.SphereGeometry(290, 48, 24),
    new T.ShaderMaterial({
      side: T.BackSide,
      depthWrite: false,
      uniforms: { time },
      vertexShader: `varying vec3 dir;
void main(){dir=position;gl_Position=projectionMatrix*viewMatrix*vec4(cameraPosition+position,1.);}`,
      fragmentShader:
        noise +
        `
varying vec3 dir;uniform float time;
void main(){
 vec3 d=normalize(dir);
 float r=distance(d,normalize(vec3(.36,.256,-1.)));
 vec3 c=mix(vec3(2.,.79,.37),vec3(.35,.14,.26),smoothstep(.02,.37,d.y));
 c=mix(c,vec3(.021,.046,.12),smoothstep(.27,.65,d.y));
 vec2 uv=d.xz/max(.04,d.y+.12)*vec2(2.,6.)+time*.012;
 float cloud=noise(uv)*.62+noise(uv*2.6)*.27+.11*noise(uv*7.);
 c=mix(c,vec3(.13,.075,.15),smoothstep(.47,.75,cloud)*.65);
 c+=vec3(1.,.37,.09)*(2.2*exp(-7.*r)+11.*(1.-smoothstep(.049,.051,r)));
 gl_FragColor=vec4(c,1.);
` +
        output,
    }),
  );
  scene.add(sky);
  const base = Reflector.ReflectorShader;
  const water = new Reflector(new T.PlaneGeometry(340, 340), {
    textureWidth: 1024,
    textureHeight: 640,
    multisample: 0,
    clipBias: 0.001,
    shader: {
      ...base,
      uniforms: { ...base.uniforms, time },
      vertexShader:
        "varying vec3 world;\n" +
        base.vertexShader.replace(
          "void main() {",
          "void main(){world=(modelMatrix*vec4(position,1.)).xyz;",
        ),
      fragmentShader:
        noise +
        `
uniform sampler2D tDiffuse; uniform float time;
varying vec4 vUv; varying vec3 world;
void main(){
 vec2 p=world.xz;
 vec2 q=p*vec2(1.,6.);
 float a=noise(q+vec2(time*.7,time))-.5;
 float b=noise(q*2.7-vec2(time*.5,time*1.8))-.5;
 vec3 eye=normalize(cameraPosition-world);
 float wave=a+.48*b+.14*sin(p.y*7.+time+noise(p)*6.);
 vec2 uv=vUv.xy/vUv.w+vec2(.009*b,.044*wave)*smoothstep(.0,.18,eye.y);
 vec3 refl=texture2D(tDiffuse,clamp(uv,.001,.999)).rgb;
 float fresnel=pow(1.-max(0.,eye.y),3.);
 vec3 c=mix(vec3(.008,.063,.086),refl,.32+.65*fresnel);
 float path=exp(-55.*abs(eye.x+.349+b*.09));
 c+=vec3(3.,1.,.24)*path*smoothstep(.1,.43,wave);
 gl_FragColor=vec4(c,1.);
` +
        output,
    },
  });
  water.rotation.x = -Math.PI / 2;
  water.material.uniforms.time = time;
  scene.add(water);
  scene.fog = new T.FogExp2(0xef9986, 0.018);
  scene.add(new T.HemisphereLight(0xffe3ff, 0x63517b, 1.45));
  const sun = new T.DirectionalLight(0xffb063, 3.8);
  sun.position.set(16, 14, -24);
  sun.castShadow = true;
  Object.assign(sun.shadow.camera, {
    left: -18,
    right: 18,
    top: 18,
    bottom: -18,
    far: 75,
  });
  sun.shadow.mapSize.set(2048, 2048);
  sun.shadow.normalBias = 0.035;
  scene.add(sun);
}
