// дюни на початку й у кінці сторінки та переходи шпалер
const GL = (() => {
  const vs = 'attribute vec2 p;varying vec2 uv;void main(){uv=vec2(p.x*.5+.5,.5-p.y*.5);gl_Position=vec4(p,0.,1.);}'
  function make(canvas, fs) {
    const g = canvas.getContext('webgl', { antialias: false, alpha: false, preserveDrawingBuffer: true })
    if (!g) return null
    const pr = g.createProgram()
    for (const [t, s] of [[g.VERTEX_SHADER, vs], [g.FRAGMENT_SHADER, fs]]) {
      const sh = g.createShader(t); g.shaderSource(sh, s); g.compileShader(sh)
      if (!g.getShaderParameter(sh, g.COMPILE_STATUS)) { console.error(g.getShaderInfoLog(sh)); return null }
      g.attachShader(pr, sh)
    }
    g.linkProgram(pr); g.useProgram(pr)
    g.bindBuffer(g.ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), g.STATIC_DRAW)
    const a = g.getAttribLocation(pr, 'p'); g.enableVertexAttribArray(a); g.vertexAttribPointer(a, 2, g.FLOAT, false, 0, 0)
    const at = {}
    const set = (n, ...v) => { at[n] ??= g.getUniformLocation(pr, n); g['uniform' + v.length + 'f'](at[n], ...v) }
    return { g, pr, set, draw() { g.viewport(0, 0, canvas.width, canvas.height); set('res', canvas.width, canvas.height); g.drawArrays(g.TRIANGLES, 0, 3) } }
  }
  const dunes = `precision highp float;varying vec2 uv;
  uniform vec2 res,moon,mouse;uniform float t,rise,drop,push,R;uniform vec3 sky,glow,near,far,bg,disc;uniform float stars;
  float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
  void main(){
    float asp=res.x/res.y;vec2 u=uv;float x=(u.x-.5)*asp;
    vec3 c=mix(sky,glow,pow(smoothstep(0.,.78,u.y),1.7));
    for(int k=0;k<2;k++){float s=k==0?24.:46.;vec2 p=vec2(u.x*asp,u.y+t*(k==0?.004:.002))*s,id=floor(p),q=fract(p)-.5;float h=hash(id+float(k)*17.);
      vec2 o=(vec2(hash(id+3.1),hash(id+7.7))-.5)*.7;
      c=mix(c,disc,(1.-smoothstep(0.,.07,length(q-o)))*step(.84,h)*(.45+.45*sin(t*(1.+h*2.)+h*40.))*stars*(1.-u.y*.9));}
    vec2 d=vec2((u.x-moon.x)*asp,u.y-moon.y-drop*.35-(1.-rise)*.5);float l=length(d),px=1.4/res.y;
    c=mix(c,disc,.34*exp(-max(l-R,0.)*6.5));c=mix(c,disc,1.-smoothstep(R-px,R+px,l));
    for(int i=0;i<5;i++){float f=float(i);
      float a=.034+f*.004,sp=.045+f*.02;
      float y=.63+f*.082+(1.-rise)*(.16+f*.13)-drop*(.05+f*.03)
        +a*sin(x*(2.1+f*.35)+t*sp*2.+f*1.9)+a*.55*sin(x*(3.9-f*.4)-t*sp*1.5+f*3.1);
      float mx=(u.x-mouse.x)*asp;y-=push*(.012+f*.004)*exp(-mx*mx*26.)*(1.+.5*sin(t*2.+f));
      float in_=u.y-y;
      vec3 s=mix(far,near,f/4.);s=mix(s*1.14,s*.78,clamp(in_*3.6,0.,1.));
      if(i==4)s=mix(s,bg,smoothstep(.0,1.02-y,in_));
      float line=exp(-abs(in_)*res.y/(i==2?1.7:1.1))*(i==2?.95:.4)*(.35+.65*exp(-pow(x-(moon.x-.5)*asp,2.)*1.6));
      c=mix(c,s,smoothstep(-px,px,in_));c=mix(c,disc,line);}
    c=mix(c,bg,smoothstep(.93,1.,u.y));
    c+=(hash(gl_FragCoord.xy)-.5)/255.;gl_FragColor=vec4(c,1.);}`
  // той самий wall.frag, що в оболонці, лише записаний для браузера
  const wall = `precision highp float;varying vec2 uv;uniform vec2 res,origin;uniform float p,mode,seed;uniform vec3 accent;uniform sampler2D a,b;
  const float PI=3.14159265;
  vec3 A(vec2 u){return texture2D(a,clamp(u,.001,.999)).rgb;}vec3 B(vec2 u){return texture2D(b,clamp(u,.001,.999)).rgb;}
  float hash(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7))+seed)*43758.5453);}
  float noise(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
  float fbm(vec2 v){return noise(v)*.55+noise(v*2.1)*.28+noise(v*4.3)*.17;}
  void main(){vec2 u=uv;float asp=res.x/max(res.y,1.);vec2 s=vec2(asp,1.);vec3 c;int m=int(mode+.5);
  if(m==1){c=mix(A((u-origin)/(1.+.5*p)+origin),B((u-origin)/(1.25-.25*p)+origin),smoothstep(.15,.85,p));}
  else if(m==2){vec2 d=(u-origin)*s;float far=length(max(origin,1.-origin)*s)+.12,l=length(d),r=p*far;float lens=exp(-pow((l-r)*14.,2.))*(1.-p);vec2 w=l>0.?d/l/s*lens*.03:vec2(0.);c=mix(B(u-w),A(u-w),smoothstep(r-.004,r+.004,l))+accent*lens*.35;}
  else if(m==3){float h=p*.5,x=abs(u.x-.5),dir=sign(u.x-.5);vec3 n=B((u-.5)/(1.12-.12*p)+.5)*mix(1.,.55,smoothstep(h-.12,h,x)*(1.-p));c=x<h?n:A(vec2(u.x-dir*h,u.y));}
  else if(m==4){float e=1.-p;c=u.x>e?B(vec2(mix(u.x-e,u.x,p),u.y)):A(vec2(u.x+p*.35,u.y))*mix(1.,.45,smoothstep(e-.16,e,u.x)*min(1.,p*4.));}
  else if(m==5){float e=1.-p;c=u.y>e?B(vec2(u.x,mix(u.y-e,u.y,p))):A(vec2(u.x,u.y+p*.3))*mix(1.,.45,smoothstep(e-.2,e,u.y)*min(1.,p*4.));}
  else if(m==6){float amp=.035+.03*sin(PI*p);float y1=1.12-1.26*p+amp*sin(u.x*7.+p*9.+seed)+amp*.5*sin(u.x*15.-p*13.);float y2=y1-.05-.03*sin(u.x*5.-p*7.+1.);float deep=max(0.,u.y-y1);
    vec2 w=vec2(sin(u.y*38.+p*22.),cos(u.x*30.+p*18.))*.012*exp(-deep*5.)*(1.-p);vec3 old=A(u),wet=mix(A(u+w),accent,.35);c=u.y>y1?B(u+w)+accent*exp(-deep*60.)*.55*(1.-p*p):u.y>y2?wet:old;float aa=1.5/res.y;c=mix(old,c,smoothstep(y2-aa,y2+aa,u.y));}
  else if(m==7){vec2 d=(u-origin)*s;float far=length(max(origin,1.-origin)*s)+.35,l=length(d),r=p*far,q=l-r;float env=exp(-q*q*26.)*(1.-p);float wv=sin(q*62.)*env;vec2 w=l>0.?d/l/s*wv*.028:vec2(0.);c=mix(B(u+w),A(u+w),smoothstep(-.16,.06,q))+accent*max(0.,wv)*.22;}
  else if(m==8){float n=fbm(u*s*3.2+vec2(0.,p*.5)),t=p*1.5-.25,k=1.-smoothstep(t-.16,t+.16,n);c=mix(A(u+(n-.5)*.08*p),B(u-(n-.5)*.08*(1.-p)),k)+accent*k*(1.-k)*.7;}
  else if(m==9){float n=14.,i=floor(u.x*n),q=clamp(p*1.9-i/n*.9,0.,1.);q=q*q*(3.-2.*q);float up=mod(i,2.)<.5?1.:-1.,y=up>0.?u.y:1.-u.y;c=y>1.-q?B(vec2(u.x,u.y-up*(1.-q)*.3)):A(vec2(u.x,u.y+up*q*.3))*(1.-.4*q);}
  else if(m==10){float k=sin(PI*p),big=res.y/11.,cell=mix(1.,big,k*k);vec2 g=(floor(u*res/cell)+.5)*cell/res;g=cell<1.5?u:g;float o=smoothstep(.35,.65,p+(hash(floor(u*res/big))-.5)*.25);c=mix(A(g),B(g),o);}
  else{c=mix(A(u),B(u),smoothstep(0.,1.,p));}
  gl_FragColor=vec4(c,1.);}`
  return { make, dunes, wall }
})()
